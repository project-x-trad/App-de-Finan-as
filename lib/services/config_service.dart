import 'package:flutter/material.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/local_storage_service.dart';
import 'package:forecast_app/services/supabase_service.dart';

/// ConfigService - Dynamic Configuration (Supabase + Local)
class ConfigService extends ChangeNotifier {
  AuthService? _authService;
  
  // Feature flags
  bool _enableAI = true;
  bool _enableScanner = true;
  bool _enableCommunity = true;
  
  // Pricing
  double _soloPrice = 19.90;
  double _duoPrice = 29.90;
  double _subscriptionPrice = 19.90;
  
  // Text configs
  String _promoText = '';
  String _globalAlert = '';

  // Getters
  bool get enableAI => _enableAI;
  bool get enableScanner => _enableScanner;
  bool get enableCommunity => _enableCommunity;
  double get soloPrice => _soloPrice;
  double get duoPrice => _duoPrice;
  double get subscriptionPrice => _subscriptionPrice;
  String get promoText => _promoText;
  String get globalAlert => _globalAlert;
  bool get hasGlobalAlert => _globalAlert.isNotEmpty;

  void updateAuth(AuthService auth) {
    _authService = auth;
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    // Load from localStorage first (fast)
    _enableAI = LocalStorageService.getBool('config_ai') ?? true;
    _enableScanner = LocalStorageService.getBool('config_scanner') ?? true;
    _enableCommunity = LocalStorageService.getBool('config_community') ?? true;
    _soloPrice = LocalStorageService.getDouble('config_solo_price') ?? 19.90;
    _duoPrice = LocalStorageService.getDouble('config_duo_price') ?? 29.90;
    _promoText = LocalStorageService.getString('config_promo') ?? '';
    _globalAlert = LocalStorageService.getString('config_alert') ?? '';
    
    notifyListeners();

    // Try to load from Supabase (remote config)
    try {
      final response = await SupabaseService.client
          .from('app_config')
          .select()
          .eq('id', 'main')
          .maybeSingle();

      if (response != null) {
        _soloPrice = (response['solo_price'] as num?)?.toDouble() ?? _soloPrice;
        _duoPrice = (response['duo_price'] as num?)?.toDouble() ?? _duoPrice;
        _promoText = response['promo_text'] ?? _promoText;
        _globalAlert = response['global_alert'] ?? _globalAlert;
        _enableAI = response['enable_ai'] ?? _enableAI;
        _enableScanner = response['enable_scanner'] ?? _enableScanner;
        _enableCommunity = response['enable_community'] ?? _enableCommunity;
        
        // Cache locally
        await _saveLocalConfig();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Remote config load failed, using local: $e');
    }
  }

  Future<void> _saveLocalConfig() async {
    LocalStorageService.setBool('config_ai', _enableAI);
    LocalStorageService.setBool('config_scanner', _enableScanner);
    LocalStorageService.setBool('config_community', _enableCommunity);
    LocalStorageService.setDouble('config_solo_price', _soloPrice);
    LocalStorageService.setDouble('config_duo_price', _duoPrice);
    LocalStorageService.setString('config_promo', _promoText);
    LocalStorageService.setString('config_alert', _globalAlert);
  }

  /// Update remote config (admin only)
  Future<bool> updateRemoteConfig({
    double? soloPrice,
    double? duoPrice,
    String? promoText,
    String? globalAlert,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (soloPrice != null) updates['solo_price'] = soloPrice;
      if (duoPrice != null) updates['duo_price'] = duoPrice;
      if (promoText != null) updates['promo_text'] = promoText;
      if (globalAlert != null) updates['global_alert'] = globalAlert;

      await SupabaseService.client
          .from('app_config')
          .upsert({'id': 'main', ...updates});

      // Update local state
      if (soloPrice != null) _soloPrice = soloPrice;
      if (duoPrice != null) _duoPrice = duoPrice;
      if (promoText != null) _promoText = promoText;
      if (globalAlert != null) _globalAlert = globalAlert;

      await _saveLocalConfig();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Update remote config failed: $e');
      return false;
    }
  }

  void setFeature(String feature, bool value) {
    switch (feature) {
      case 'ai':
        _enableAI = value;
        break;
      case 'scanner':
        _enableScanner = value;
        break;
      case 'community':
        _enableCommunity = value;
        break;
    }
    _saveLocalConfig();
    notifyListeners();
  }

  /// Public alias for saving config (backwards compat)
  Future<bool> saveConfig({
    double? soloPrice,
    double? duoPrice,
    String? promoText,
    String? globalAlert,
  }) async {
    try {
      if (soloPrice != null) _soloPrice = soloPrice;
      if (duoPrice != null) _duoPrice = duoPrice;
      if (promoText != null) _promoText = promoText;
      if (globalAlert != null) _globalAlert = globalAlert;
      
      await _saveLocalConfig();
      await updateRemoteConfig(
        soloPrice: soloPrice,
        duoPrice: duoPrice,
        promoText: promoText,
        globalAlert: globalAlert,
      );
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('saveConfig error: $e');
      return false;
    }
  }
}
