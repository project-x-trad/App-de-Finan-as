import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:forecast_app/data/api_constants.dart';
import 'package:forecast_app/screens/login_screen.dart';
import 'package:forecast_app/screens/main_nav_screen.dart';
import 'package:forecast_app/screens/splash_screen.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/privacy_service.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:forecast_app/services/community_service.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:forecast_app/services/biometric_service.dart';
import 'package:forecast_app/services/currency_service.dart';
import 'package:forecast_app/services/config_service.dart';
import 'package:forecast_app/services/security_service.dart';
import 'package:forecast_app/widgets/lock_screen.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase
  await Supabase.initialize(
    url: ApiConstants.supabaseUrl,
    anonKey: ApiConstants.supabaseAnonKey,
  );
  
  Intl.defaultLocale = 'pt_BR';

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProxyProvider<AuthService, TransactionService>(
          create: (_) => TransactionService(),
          update: (_, auth, service) => service!..updateAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthService, CommunityService>(
          create: (_) => CommunityService(),
          update: (_, auth, service) => service!..updateAuth(auth),
        ),
        ChangeNotifierProvider(create: (_) => PrivacyService()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => BiometricService()),
        ChangeNotifierProvider(create: (_) => CurrencyService()),
        ChangeNotifierProxyProvider<AuthService, ConfigService>(
          create: (_) => ConfigService(),
          update: (_, auth, service) => service!..updateAuth(auth),
        ),
        ChangeNotifierProvider(create: (_) => SecurityService()),
      ],
      child: const ForecastApp(),
    ),
  );
}

class ForecastApp extends StatelessWidget {
  const ForecastApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Forecast',
          debugShowCheckedModeBanner: false,
          theme: themeProvider.themeData.copyWith(
            pageTransitionsTheme: const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: ZoomPageTransitionsBuilder(),
                TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
                TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
                TargetPlatform.windows: ZoomPageTransitionsBuilder(),
              },
            ),
          ),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('pt', 'BR')],
          home: const SplashScreen(),
        );
      },
    );
  }
}

/// AuthWrapper - Decide which screen to show based on authentication
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthService, BiometricService>(
      builder: (context, auth, bioService, _) {
        if (auth.isGuest && bioService.isAppLocked) {
          bioService.bypassForGuest();
        }
        
        return LockScreen(
          child: auth.isAuthenticated ? const MainNavScreen() : const LoginScreen(),
        );
      },
    );
  }
}
