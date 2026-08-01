import 'package:flutter/material.dart';

class PrivacyService extends ChangeNotifier {
  bool _isPrivacyMode = false;
  bool get isPrivacyMode => _isPrivacyMode;

  PrivacyService() {
    // Sensors disabled for Lite Version
  }

  void togglePrivacyMode() {
    _isPrivacyMode = !_isPrivacyMode;
    notifyListeners();
  }
}
