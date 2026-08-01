import 'package:flutter/material.dart';
import 'package:forecast_app/services/local_storage_service.dart';
import 'dart:async';

class SecurityService extends ChangeNotifier {
  // Mocking Dependencies for Web Build
  // StreamSubscription? _accelerometerSubscription; 

  // State
  bool _isBalanceHidden = false;
  bool _isBiometricsEnabled = false;
  bool _isShakeEnabled = false;
  bool _isAuthenticated = false;

  // Getters
  bool get isBalanceHidden => _isBalanceHidden;
  bool get isBiometricsEnabled => _isBiometricsEnabled;
  bool get isShakeEnabled => _isShakeEnabled;
  bool get isAuthenticated => _isAuthenticated;

  SecurityService() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    _isBiometricsEnabled = LocalStorageService.getBool('isBiometricsEnabled') ?? false;
    _isShakeEnabled = LocalStorageService.getBool('isShakeEnabled') ?? false;
    
    _isBalanceHidden = false; 

    if (_isBiometricsEnabled) {
      _triggerBiometricAuth();
    } else {
      _isAuthenticated = true; 
    }

    if (_isShakeEnabled) {
      // _startShakeDetection(); // Removed
    }
    notifyListeners();
  }

  // --- BIOMETRICS (MOCKED) ---
  
  Future<void> _triggerBiometricAuth() async {
    debugPrint('SecurityService: Biometrics bypassed for Web Build.');
    await Future.delayed(const Duration(milliseconds: 500)); 
    _isAuthenticated = true; 
    notifyListeners();
  }

  Future<void> toggleBiometrics(bool enable) async {
    _isBiometricsEnabled = enable;
    LocalStorageService.setBool('isBiometricsEnabled', enable);
    notifyListeners();
  }

  // --- SHAKE DETECTION (REMOVED) ---

  Future<void> toggleShake(bool enable) async {
    _isShakeEnabled = enable;
    LocalStorageService.setBool('isShakeEnabled', enable);
    
    if (enable) {
       debugPrint("Shake to Hide not supported in Web Lite");
    }
    notifyListeners();
  }

  // --- PRIVACY ---

  void toggleBalancePrivacy() {
    _isBalanceHidden = !_isBalanceHidden;
    notifyListeners();
  }
  
  void _toggleBalancePrivacy({required bool forcedValue}) {
    if (_isBalanceHidden != forcedValue) {
      _isBalanceHidden = forcedValue;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    // _accelerometerSubscription?.cancel();
    super.dispose();
  }
}
