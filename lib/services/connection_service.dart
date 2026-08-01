import 'package:flutter/foundation.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/supabase_service.dart';

/// Modelo de uma conexão entre usuários
class UserConnection {
  final String id;
  final String userId;
  final String connectedUserId;
  final String connectionType; // 'casal' | 'amigo' | 'outros'
  final bool showCombined;
  final String? connectedEmail;
  final String? connectedPartnerCode;
  final String? connectedDisplayName; // nome de exibição do perfil
  final DateTime createdAt;

  UserConnection({
    required this.id,
    required this.userId,
    required this.connectedUserId,
    required this.connectionType,
    required this.showCombined,
    this.connectedEmail,
    this.connectedPartnerCode,
    this.connectedDisplayName,
    required this.createdAt,
  });

  /// Preferência: display_name > parte do email
  String get displayName {
    if (connectedDisplayName != null && connectedDisplayName!.trim().isNotEmpty) {
      return connectedDisplayName!.trim();
    }
    if (connectedEmail == null) return 'Usuário';
    final name = connectedEmail!.split('@').first;
    return name.length > 14 ? '${name.substring(0, 14)}...' : name;
  }

  String get initial => displayName.isNotEmpty ? displayName[0].toUpperCase() : '?';

  String get typeLabel {
    switch (connectionType) {
      case 'casal':
        return '💑 Casal';
      case 'amigo':
        return '🤝 Amigo(a)';
      default:
        return '👤 Outro';
    }
  }

  factory UserConnection.fromRow(Map<String, dynamic> row) {
    return UserConnection(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      connectedUserId: row['connected_user_id'] as String,
      connectionType: row['connection_type'] as String? ?? 'outros',
      showCombined: row['show_combined'] as bool? ?? false,
      connectedEmail: row['profiles']?['email'] as String?,
      connectedPartnerCode: row['profiles']?['partner_code'] as String?,
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '') ??
              DateTime.now(),
    );
  }
}

/// ConnectionService — gerencia conexões entre usuários
class ConnectionService extends ChangeNotifier {
  AuthService? _authService;
  List<UserConnection> _connections = [];
  bool _isLoading = false;
  String? _lastError;

  List<UserConnection> get connections => _connections;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  /// Conexões com visibilidade conjunta ativa
  List<UserConnection> get combinedConnections =>
      _connections.where((c) => c.showCombined).toList();

  void updateAuth(AuthService auth) {
    _authService = auth;
    if (auth.isAuthenticated && !(auth.isGuest)) {
      loadConnections();
    } else {
      _connections = [];
      notifyListeners();
    }
  }

  Future<void> loadConnections() async {
    final userId = _authService?.userId;
    if (userId == null || userId == 'guest_local') return;

    _isLoading = true;
    notifyListeners();

    try {
      // Carrega as conexões e os dados do perfil conectado em queries separadas
      // para evitar problemas com joins no Supabase
      final rows = await SupabaseService.client
          .from('user_connections')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final List<UserConnection> result = [];

      for (final row in rows as List) {
        final connectedId = row['connected_user_id'] as String;

        // Busca o perfil do usuário conectado separadamente
        Map<String, dynamic>? profile;
        try {
          profile = await SupabaseService.client
              .from('profiles')
              .select('email, partner_code, display_name')
              .eq('id', connectedId)
              .maybeSingle();
        } catch (_) {}

        result.add(UserConnection(
          id: row['id'] as String,
          userId: row['user_id'] as String,
          connectedUserId: connectedId,
          connectionType: row['connection_type'] as String? ?? 'outros',
          showCombined: row['show_combined'] as bool? ?? false,
          connectedEmail: profile?['email'] as String?,
          connectedPartnerCode: profile?['partner_code'] as String?,
          connectedDisplayName: profile?['display_name'] as String?,
          createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ?? DateTime.now(),
        ));
      }

      _connections = result;
      debugPrint('✅ Loaded ${_connections.length} connections');
    } catch (e) {
      _lastError = e.toString();
      debugPrint('❌ Load connections error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Conecta com outro usuário pelo código
  Future<Map<String, dynamic>> connectByCode(
      String code, String type) async {
    // Normaliza: remove espaços, coloca maiúsculo
    // Aceita com ou sem traço: "FF30136" vira "FF30-136" se tiver 7 chars
    String normalized = code.trim().toUpperCase().replaceAll(' ', '');

    // Se não tem traço e tem 7 caracteres, insere o traço na posição 4
    if (!normalized.contains('-') && normalized.length == 7) {
      normalized = '${normalized.substring(0, 4)}-${normalized.substring(4)}';
    }

    try {
      final result = await SupabaseService.client.rpc(
        'connect_user_by_code',
        params: {'code_input': normalized, 'conn_type': type},
      );

      if (result['success'] == true) {
        await loadConnections();
      }

      return Map<String, dynamic>.from(result as Map);
    } catch (e) {
      debugPrint('❌ Connect error: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Alterna visibilidade conjunta
  Future<void> toggleCombinedView(
      String targetUserId, bool showCombined) async {
    try {
      await SupabaseService.client.rpc(
        'toggle_combined_view',
        params: {
          'target_user_id': targetUserId,
          'show_combined': showCombined,
        },
      );

      final idx = _connections
          .indexWhere((c) => c.connectedUserId == targetUserId);
      if (idx != -1) {
        final c = _connections[idx];
        _connections[idx] = UserConnection(
          id: c.id,
          userId: c.userId,
          connectedUserId: c.connectedUserId,
          connectionType: c.connectionType,
          showCombined: showCombined,
          connectedEmail: c.connectedEmail,
          connectedPartnerCode: c.connectedPartnerCode,
          createdAt: c.createdAt,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('❌ Toggle combined view error: $e');
    }
  }

  /// Remove uma conexão
  Future<bool> removeConnection(String targetUserId) async {
    try {
      await SupabaseService.client.rpc(
        'remove_connection',
        params: {'target_user_id': targetUserId},
      );
      _connections
          .removeWhere((c) => c.connectedUserId == targetUserId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Remove connection error: $e');
      return false;
    }
  }

  void clear() {
    _connections = [];
    notifyListeners();
  }
}
