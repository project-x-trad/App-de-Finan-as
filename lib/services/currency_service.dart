import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Currency Service - V10 Travel Mode
/// Gerencia multi-currency e conversão visual
class CurrencyService extends ChangeNotifier {
  String _currencyCode = 'BRL';
  
  String get currencyCode => _currencyCode;
  String get currencySymbol => _currencySymbols[_currencyCode] ?? 'R\$';
  String get currencyName => _currencyNames[_currencyCode] ?? 'Real';
  bool get isTravelMode => _currencyCode != 'BRL';
  
  // Taxas de conversão simuladas (BRL -> X)
  static const Map<String, double> _conversionRates = {
    'BRL': 1.0,
    'USD': 5.5,  // 1 USD = 5.5 BRL
    'EUR': 6.0,  // 1 EUR = 6.0 BRL
    'GBP': 6.8,  // 1 GBP = 6.8 BRL
  };
  
  static const Map<String, String> _currencySymbols = {
    'BRL': 'R\$',
    'USD': '\$',
    'EUR': '€',
    'GBP': '£',
  };
  
  static const Map<String, String> _currencyNames = {
    'BRL': 'Real Brasileiro',
    'USD': 'Dólar Americano',
    'EUR': 'Euro',
    'GBP': 'Libra Esterlina',
  };
  
  static const Map<String, String> _currencyFlags = {
    'BRL': '🇧🇷',
    'USD': '🇺🇸',
    'EUR': '🇪🇺',
    'GBP': '🇬🇧',
  };
  
  String get currentFlag => _currencyFlags[_currencyCode] ?? '🇧🇷';
  
  List<String> get availableCurrencies => _currencySymbols.keys.toList();
  
  /// Mudar moeda principal
  void setCurrency(String code) {
    if (_currencySymbols.containsKey(code)) {
      _currencyCode = code;
      notifyListeners();
    }
  }
  
  /// Converter valor de BRL para moeda atual
  double convert(double brlValue) {
    final rate = _conversionRates[_currencyCode] ?? 1.0;
    return brlValue / rate;
  }
  
  /// Formatar valor na moeda atual
  String format(double brlValue) {
    final converted = convert(brlValue);
    final formatter = NumberFormat.currency(
      locale: _currencyCode == 'BRL' ? 'pt_BR' : 'en_US',
      symbol: currencySymbol,
      decimalDigits: 2,
    );
    return formatter.format(converted);
  }
  
  /// Formatar apenas com símbolo e valor (compacto)
  String formatCompact(double brlValue) {
    final converted = convert(brlValue);
    return '$currencySymbol ${converted.toStringAsFixed(2)}';
  }
  
  /// Obter detalhes de uma moeda
  Map<String, String> getCurrencyDetails(String code) {
    return {
      'code': code,
      'symbol': _currencySymbols[code] ?? '',
      'name': _currencyNames[code] ?? '',
      'flag': _currencyFlags[code] ?? '',
    };
  }
}
