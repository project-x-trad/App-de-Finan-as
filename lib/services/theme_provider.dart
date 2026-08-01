import 'package:flutter/material.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/local_storage_service.dart';

// PRESETS DE CORES
class AppColors {
  static const Color purple = Color(0xFF6200EA);
  static const Color blue = Color(0xFF2962FF);
  static const Color green = Color(0xFF00C853);
  static const Color orange = Color(0xFFFF6D00);
  static const Color pink = Color(0xFFC51162);
  static const Color teal = Color(0xFF00BFA5);

  static const List<Color> all = [purple, blue, green, orange, pink, teal];
}

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  Color _primaryColor = Colors.blue;
  String _userName = 'Usuário';
  double _monthlyGoal = 0.0;
  String _avatarPath = 'assets/avatars/hero_default.png';

  ThemeMode get themeMode => _themeMode;
  Color get primaryColor => _primaryColor;
  String get userName => _userName;
  double get monthlyGoal => _monthlyGoal;
  String get avatarPath => _avatarPath;

  bool get isDarkMode {
    if (_themeMode == ThemeMode.system) {
      return WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }

  ThemeProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final theme = LocalStorageService.getString('theme_mode');
    if (theme == 'dark') _themeMode = ThemeMode.dark;
    else if (theme == 'light') _themeMode = ThemeMode.light;
    else _themeMode = ThemeMode.system;

    final colorVal = LocalStorageService.getInt('primary_color');
    if (colorVal != null) {
      _primaryColor = Color(colorVal);
    }

    _userName = LocalStorageService.getString('user_name') ?? 'Usuário';
    _monthlyGoal = LocalStorageService.getDouble('monthly_goal') ?? 0.0;
    _avatarPath = LocalStorageService.getString('avatar_path') ?? 'assets/avatars/hero_default.png';
    
    notifyListeners();
  }

  void updateTheme({bool? isDark, Color? color}) {
    if (isDark != null) {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
      LocalStorageService.setString('theme_mode', isDark ? 'dark' : 'light');
    }
    
    if (color != null) {
      _primaryColor = color;
      LocalStorageService.setInt('primary_color', color.value);
    }
    
    notifyListeners();
  }

  void updateProfile({String? name, double? goal, String? avatar}) {
    if (name != null) {
      _userName = name;
      LocalStorageService.setString('user_name', name);
    }
    if (goal != null) {
      _monthlyGoal = goal;
      LocalStorageService.setDouble('monthly_goal', goal);
    }
    if (avatar != null) {
      _avatarPath = avatar;
      LocalStorageService.setString('avatar_path', avatar);
    }
    notifyListeners();
  }

  ThemeData get themeData {
    final brightness = isDarkMode ? Brightness.dark : Brightness.light;
    final textPrimary = isDarkMode ? Colors.white : Colors.black87;
    final textSecondary = isDarkMode ? Colors.white70 : Colors.black54;
    final surfaceGlass = isDarkMode ? const Color(0xFF1E1E2C) : Colors.white; // Solid fallback for now, or use withOpacity if you want glass

    // Simple Text Theme using Roboto fallback
    final textTheme = ThemeData(brightness: brightness).textTheme.apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
      fontFamily: 'Roboto',
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      primaryColor: _primaryColor,
      scaffoldBackgroundColor: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F5F7),
      
      colorScheme: ColorScheme.fromSeed(
        seedColor: _primaryColor,
        brightness: brightness,
        primary: _primaryColor,
        secondary: _primaryColor,
        surface: surfaceGlass,
        onSurface: textPrimary,
      ),

      textTheme: textTheme,

      cardTheme: CardTheme(
        color: surfaceGlass,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: isDarkMode ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
              width: 1
            )
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.outfit(
          color: textPrimary, 
          fontSize: 20, 
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceGlass,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), 
          borderSide: BorderSide(color: _primaryColor, width: 2)
        ),
        labelStyle: TextStyle(color: textSecondary),
        prefixIconColor: textSecondary,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          elevation: 8,
          shadowColor: _primaryColor.withOpacity(0.4),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        elevation: 10,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceGlass,
        indicatorColor: _primaryColor.withOpacity(0.2),
        labelTextStyle: WidgetStateProperty.all(GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500)),
      ),
      
      iconTheme: IconThemeData(color: _primaryColor),
    );
  }
}

/// Compatibility Layer for Legacy Code that still refers to AdaptiveColors
class AdaptiveColors {
  static Color primary(BuildContext context) => Theme.of(context).primaryColor;
  static Color secondary(BuildContext context) => Theme.of(context).colorScheme.secondary;
  static Color error(BuildContext context) => Theme.of(context).colorScheme.error;
  
  static Color background(BuildContext context) => Theme.of(context).scaffoldBackgroundColor;
  static Color surface(BuildContext context) => Theme.of(context).cardTheme.color!;
  static Color textPrimary(BuildContext context) => Theme.of(context).textTheme.bodyLarge!.color!;
  static Color textSecondary(BuildContext context) => Theme.of(context).textTheme.bodyMedium!.color!;
  static Color textMuted(BuildContext context) => Theme.of(context).hintColor;
  static Color surfaceGlass(BuildContext context) => Theme.of(context).cardTheme.color!;
  static Color border(BuildContext context) => Theme.of(context).dividerColor.withOpacity(0.1);
}
