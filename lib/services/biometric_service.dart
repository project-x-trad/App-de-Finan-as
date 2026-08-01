import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forecast_app/services/local_storage_service.dart';

/// Biometric Service - V9 Security Hardening (WEB COMPATIBLE)
/// Gerencia autenticação biométrica e armazenamento (Mockado/LocalStorage)
class BiometricService extends ChangeNotifier {
  // Mocking Dependencies for Web Build
  
  bool _isAuthenticated = false;
  bool _isBiometricAvailable = false;
  bool _isAppLocked = false; // Default unlocked for Web
  
  bool get isAuthenticated => _isAuthenticated;
  bool get isBiometricAvailable => _isBiometricAvailable;
  bool get isAppLocked => _isAppLocked;
  
  BiometricService() {
    _initService();
  }
  
  /// Inicialização do serviço
  Future<void> _initService() async {
    _isBiometricAvailable = false; // Web doesn't support native biometric
    _isAuthenticated = true;
    notifyListeners();
  }
  
  /// Verificar se biometria está disponível
  Future<void> _checkBiometricAvailability() async {
    _isBiometricAvailable = false;
    notifyListeners();
  }
  
  /// Autenticar com biometria (Simulado)
  Future<bool> authenticate({String reason = 'Por favor, autentique-se para continuar'}) async {
    debugPrint('BiometricService: Mock Auth called.');
    _isAuthenticated = true;
    _isAppLocked = false;
    notifyListeners();
    return true;
  }
  
  /// Bloquear o app
  void lockApp() {
    // Web usually doesn't need lock on pause
    if (kIsWeb) return;
  }
  
  /// Desbloquear
  void unlockApp() {
    _isAppLocked = false;
    notifyListeners();
  }
  
  void bypassForGuest() {
    _isAuthenticated = true;
    _isAppLocked = false;
    notifyListeners();
  }
  
  // ===== Storage (Now using LocalStorageService for Web compatibility) =====
  
  Future<void> saveSecureToken(String key, String value) async {
    LocalStorageService.setString('SECURE_$key', value);
  }
  
  Future<String?> readSecureToken(String key) async {
    return LocalStorageService.getString('SECURE_$key');
  }
  
  Future<void> deleteSecureToken(String key) async {
    LocalStorageService.remove('SECURE_$key');
  }
  
  Future<void> clearAllSecureTokens() async {
    // Inefficient but functional for this scope - NO CLEAR ALL Method in LocalStorageService yet?
    // Let's rely on remove individually for now or implement clear in service.
    // LocalStorageService.clear() exists.
    LocalStorageService.clear();
  }
  
  // ===== PIN do App =====
  
  static const String _pinKey = 'app_pin';
  
  Future<bool> hasPinConfigured() async {
    final pin = await readSecureToken(_pinKey);
    return pin != null && pin.isNotEmpty;
  }
  
  Future<void> setAppPin(String pin) async {
    await saveSecureToken(_pinKey, pin);
  }
  
  Future<bool> verifyAppPin(String pin) async {
    final storedPin = await readSecureToken(_pinKey);
    return storedPin == pin;
  }
  
  Future<void> removeAppPin() async {
    await deleteSecureToken(_pinKey);
  }
}
