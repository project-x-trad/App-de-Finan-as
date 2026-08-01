import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:forecast_app/services/supabase_service.dart';

class AuthService extends ChangeNotifier {
  // User state
  User? _user;
  String? _email;
  
  // V7: Ghost Mode
  bool _isGuest = false;
  int _guestTransactionCount = 0;
  
  // V7: Premium & Duo Flow
  bool _isPremium = false;
  String? _householdId;
  String? _partnerCode;
  bool _isDuoMode = false;

  // Getters
  bool get isAuthenticated => _user != null || _isGuest;
  String? get userId => _user?.id ?? (_isGuest ? 'guest_local' : null);
  String? get token => null; // Supabase handles tokens internally
  String? get email => _email ?? _user?.email;
  
  // V8: Admin Check
  static const String _adminEmail = 'danrley72@hotmail.com';
  bool get isAdmin => email?.toLowerCase() == _adminEmail.toLowerCase();
  
  // V7 Getters
  bool get isGuest => _isGuest;
  bool get isPremium => _isPremium;
  String? get householdId => _householdId;
  String? get partnerCode => _partnerCode;
  bool get isDuoMode => _isDuoMode;
  int get guestTransactionCount => _guestTransactionCount;
  bool get shouldShowPaywall => _isGuest && _guestTransactionCount >= 5;
  bool get hasPartner => _householdId != null;

  AuthService() {
    _initAuthListener();
  }

  void _initAuthListener() {
    // Listen to auth state changes
    SupabaseService.authStateChanges.listen((data) {
      final session = data.session;
      _user = session?.user;
      _email = _user?.email;
      
      if (_user != null) {
        _isGuest = false;
        _loadUserProfile();
      }
      
      notifyListeners();
    });
    
    // Check current session
    _user = SupabaseService.currentUser;
    _email = _user?.email;
    if (_user != null) {
      _loadUserProfile();
    }
  }

  /// Load user profile from Supabase
  Future<void> _loadUserProfile() async {
    if (_user == null) return;
    
    try {
      final response = await SupabaseService.client
          .from('profiles')
          .select()
          .eq('id', _user!.id)
          .maybeSingle();
      
      if (response != null) {
        _isPremium = response['is_premium'] ?? false;
        _householdId = response['family_id'];
        _partnerCode = response['partner_code'];
        _isDuoMode = _householdId != null;
        notifyListeners();
      } else {
        // Create profile if not exists
        await _createProfile();
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  Future<void> _createProfile() async {
    if (_user == null) return;
    
    try {
      await SupabaseService.client.from('profiles').insert({
        'id': _user!.id,
        'email': _user!.email,
        'partner_code': generatePartnerCode(),
      });
    } catch (e) {
      debugPrint('Error creating profile: $e');
    }
  }

  /// Login as Anonymous Guest (Supabase Anonymous Auth)
  Future<void> loginAsGuest() async {
    try {
      final response = await SupabaseService.client.auth.signInAnonymously();
      
      if (response.user != null) {
        _user = response.user;
        _isGuest = true;
        _guestTransactionCount = 0;
        await _createProfile();
        notifyListeners();
        debugPrint('✅ Guest login successful: ${_user!.id}');
      }
    } catch (e) {
      debugPrint('❌ Guest login failed: $e');
      // Fallback to local-only mode
      _isGuest = true;
      _guestTransactionCount = 0;
      notifyListeners();
    }
  }

  /// Login with Email/Password
  Future<void> login(String email, String password) async {
    try {
      final response = await SupabaseService.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      
      if (response.user != null) {
        _user = response.user;
        _email = email;
        _isGuest = false;
        await _loadUserProfile();
        notifyListeners();
        debugPrint('✅ Login successful: ${_user!.id}');
      } else {
        throw Exception('Email ou senha incorretos.');
      }
    } on AuthException catch (e) {
      debugPrint('❌ Login AuthException: ${e.message}');
      if (e.message.contains('Invalid login credentials')) {
        throw Exception('Email ou senha incorretos.');
      } else if (e.message.contains('Email not confirmed')) {
        throw Exception('Email não confirmado. Verifique sua caixa de entrada.');
      }
      throw Exception(e.message);
    } catch (e) {
      debugPrint('❌ Login failed: $e');
      rethrow;
    }
  }

  /// Register new user
  Future<void> register(String email, String password, {String? name}) async {
    try {
      final response = await SupabaseService.client.auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
      );
      
      if (response.user != null) {
        _user = response.user;
        _email = email;
        _isGuest = false;
        await _createProfile();
        notifyListeners();
        debugPrint('✅ Registration successful: ${_user!.id}');
      } else {
        throw Exception('Não foi possível criar a conta.');
      }
    } on AuthException catch (e) {
      debugPrint('❌ Registration AuthException: ${e.message}');
      if (e.message.contains('User already registered') || e.message.contains('already_exists')) {
        throw Exception('Este email já está cadastrado. Tente entrar ou redefinir a senha.');
      }
      throw Exception(e.message);
    } catch (e) {
      debugPrint('❌ Registration failed: $e');
      rethrow;
    }
  }

  /// Logout
  Future<void> logout() async {
    try {
      await SupabaseService.client.auth.signOut();
    } catch (e) {
      debugPrint('Logout error: $e');
    }
    
    _user = null;
    _email = null;
    _isGuest = false;
    _isPremium = false;
    _householdId = null;
    _partnerCode = null;
    _isDuoMode = false;
    notifyListeners();
  }

  /// Reset Password
  Future<bool> resetPassword(String email) async {
    try {
      await SupabaseService.client.auth.resetPasswordForEmail(email);
      return true;
    } catch (e) {
      debugPrint('Reset password failed: $e');
      return false;
    }
  }

  /// Generate Partner Code
  String generatePartnerCode() {
    if (_partnerCode != null) return _partnerCode!;
    
    final random = Random();
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final code = List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
    final number = random.nextInt(900) + 100;
    _partnerCode = '$code-$number';
    return _partnerCode!;
  }

  /// Connect Partner (Secure RPC)
  Future<bool> connectPartner(String code) async {
    debugPrint('Tentando conectar com código via RPC: $code');

    if (!code.contains('-') || code.length < 6) return false;
    
    try {
      if (_user == null) throw Exception("Usuário não autenticado");

      // V78: Use Secure RPC
      final bool success = await SupabaseService.client
          .rpc('connect_partner_by_code', params: {'code_input': code});

      if (success) {
        // Optimistic UI update or reload profile
        // We'll reload to be sure
        await _loadUserProfile();
        debugPrint('✅ Conexão RPC efetuada com sucesso!');
        return true;
      } else {
        return false;
      }
    } catch (e) {
      debugPrint('❌ Erro RPC ao conectar parceiro: $e');
      return false;
    }
  }

  /// Toggle Duo Mode
  void toggleDuoMode() {
    if (_householdId != null) {
      _isDuoMode = !_isDuoMode;
      notifyListeners();
    }
  }

  /// Increment Guest Transaction Count
  void incrementGuestTransactions() {
    if (_isGuest) {
      _guestTransactionCount++;
      notifyListeners();
    }
  }

  /// Upgrade to Premium (Secure RPC)
  Future<bool> upgradeToPremium() async {
    if (_user == null) return false;
    
    try {
      // V78: Use Secure RPC
      await SupabaseService.client.rpc('activate_premium_trial');

      _isPremium = true;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Premium RPC failed: $e');
      return false;
    }
  }

  /// Convert Guest to Full Account
  Future<bool> convertGuestToAccount(String email, String password) async {
    try {
      final response = await SupabaseService.client.auth.updateUser(
        UserAttributes(email: email, password: password),
      );
      
      if (response.user != null) {
        _isGuest = false;
        _email = email;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Guest conversion failed: $e');
      return false;
    }
  }

  /// Activate Premium (for subscription screen)
  Future<bool> activatePremium({bool isDuo = false}) async {
    final success = await upgradeToPremium();
    if (success && isDuo) {
      _isDuoMode = true;
      notifyListeners();
    }
    return success;
  }
}
