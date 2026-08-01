import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:forecast_app/services/local_storage_service.dart';
import 'package:forecast_app/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// UserPreferencesService — sincroniza preferências do usuário com o Supabase
/// Foto de perfil, cor do tema, modo escuro/claro, nome e meta mensal
class UserPreferencesService {
  // ── Salvar e carregar preferências no Supabase ────────────────────────────

  /// Carrega preferências do Supabase e aplica no LocalStorage
  static Future<Map<String, dynamic>?> loadFromSupabase() async {
    final user = SupabaseService.currentUser;
    if (user == null) return null;

    try {
      final data = await SupabaseService.client
          .from('profiles')
          .select('display_name, avatar_url, theme_color, theme_mode, monthly_goal')
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) return null;

      // Sincroniza com LocalStorage
      if (data['display_name'] != null) {
        LocalStorageService.setString('user_name', data['display_name'] as String);
      }
      if (data['theme_color'] != null) {
        LocalStorageService.setInt('primary_color', data['theme_color'] as int);
      }
      if (data['theme_mode'] != null) {
        LocalStorageService.setString('theme_mode', data['theme_mode'] as String);
      }
      if (data['monthly_goal'] != null) {
        final goal = (data['monthly_goal'] as num).toDouble();
        LocalStorageService.setDouble('monthly_goal', goal);
      }
      // avatar_url não vai pro LocalStorage — é carregado via URL diretamente

      debugPrint('✅ Preferences loaded from Supabase');
      return Map<String, dynamic>.from(data as Map);
    } catch (e) {
      debugPrint('⚠️ Load preferences failed: $e');
      return null;
    }
  }

  /// Salva nome de exibição
  static Future<void> saveDisplayName(String name) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'display_name': name})
          .eq('id', user.id);
    } catch (e) {
      debugPrint('⚠️ Save display_name failed: $e');
    }
  }

  /// Salva cor do tema
  static Future<void> saveThemeColor(int colorValue) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'theme_color': colorValue})
          .eq('id', user.id);
    } catch (e) {
      debugPrint('⚠️ Save theme_color failed: $e');
    }
  }

  /// Salva modo do tema
  static Future<void> saveThemeMode(String mode) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'theme_mode': mode})
          .eq('id', user.id);
    } catch (e) {
      debugPrint('⚠️ Save theme_mode failed: $e');
    }
  }

  /// Salva meta mensal
  static Future<void> saveMonthlyGoal(double goal) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    try {
      await SupabaseService.client
          .from('profiles')
          .update({'monthly_goal': goal})
          .eq('id', user.id);
    } catch (e) {
      debugPrint('⚠️ Save monthly_goal failed: $e');
    }
  }

  // ── Upload de avatar ──────────────────────────────────────────────────────

  /// Faz upload do avatar (base64 data URL) para o Supabase Storage
  /// Retorna a URL pública ou null em caso de erro
  static Future<String?> uploadAvatar(String base64DataUrl) async {
    final user = SupabaseService.currentUser;
    if (user == null) return null;

    try {
      final base64Str = base64DataUrl.contains(',')
          ? base64DataUrl.split(',').last
          : base64DataUrl;

      final bytes = Uint8List.fromList(base64Decode(base64Str));
      final fileName = '${user.id}/avatar.jpg';

      // API compatível com storage_client 2.4.1
      await SupabaseService.client.storage
          .from('avatars')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );

      final url = SupabaseService.client.storage
          .from('avatars')
          .getPublicUrl(fileName);

      // Adiciona cache-busting para forçar reload
      final urlWithCache = '$url?t=${DateTime.now().millisecondsSinceEpoch}';

      await SupabaseService.client
          .from('profiles')
          .update({'avatar_url': url})
          .eq('id', user.id);

      debugPrint('✅ Avatar uploaded: $url');
      return urlWithCache;
    } catch (e) {
      debugPrint('⚠️ Avatar upload failed: $e');
      return null;
    }
  }

  /// Busca a URL do avatar de um usuário pelo ID
  static Future<String?> getAvatarUrl(String userId) async {
    try {
      final data = await SupabaseService.client
          .from('profiles')
          .select('avatar_url')
          .eq('id', userId)
          .maybeSingle();

      return data?['avatar_url'] as String?;
    } catch (e) {
      return null;
    }
  }

  /// Busca a URL pública do avatar do Supabase Storage diretamente
  static String getAvatarStorageUrl(String userId) {
    return SupabaseService.client.storage
        .from('avatars')
        .getPublicUrl('$userId/avatar.jpg');
  }
}
