import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:forecast_app/services/currency_service.dart';
import 'package:forecast_app/services/privacy_service.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:provider/provider.dart';

/// Watch Screen - V10 Micro Interface
/// UI minimalista para smartwatches (300x300px)
class WatchScreen extends StatelessWidget {
  const WatchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // OLED Pure Black
      body: Consumer3<TransactionService, CurrencyService, PrivacyService>(
        builder: (context, transactionService, currencyService, privacyService, _) {
          final balance = transactionService.currentBalance;
          final formattedBalance = currencyService.format(balance);
          final isPrivacy = privacyService.isPrivacyMode;
          
          return GestureDetector(
            onDoubleTap: () => Navigator.pop(context),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Hint de navegação
                  Text(
                    'FORECAST WATCH',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 4,
                      color: Colors.white.withOpacity(0.3),
                    ),
                  ).animate().fadeIn(duration: 600.ms),
                  
                  const SizedBox(height: 8),
                  
                  // Travel Badge
                  if (currencyService.isTravelMode)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AdaptiveColors.primary(context).withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('✈️', style: TextStyle(fontSize: 12)),
                          const SizedBox(width: 4),
                          Text(
                            'TRAVEL MODE ${currencyService.currentFlag}',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 200.ms),
                  
                  const Spacer(),
                  
                  // Saldo Gigante
                  Text(
                    isPrivacy ? '••••••' : formattedBalance,
                    style: GoogleFonts.inter(
                      fontSize: 42,
                      fontWeight: FontWeight.w700,
                      color: balance >= 0 ? Colors.white : AdaptiveColors.error(context),
                      letterSpacing: -1,
                    ),
                    textAlign: TextAlign.center,
                  ).animate()
                    .fadeIn(duration: 400.ms)
                    .scale(begin: const Offset(0.8, 0.8), curve: Curves.elasticOut),
                  
                  const SizedBox(height: 8),
                  
                  Text(
                    'Saldo Atual',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                  
                  const Spacer(),
                  
                  // Botão Mic Gigante
                  GestureDetector(
                    onTap: () {
                      // TODO: Ativar voice assistant
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Voice Assistant', style: GoogleFonts.inter(color: Colors.white)),
                          backgroundColor: AdaptiveColors.primary(context),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AdaptiveColors.primary(context), AdaptiveColors.primary(context).withOpacity(0.7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AdaptiveColors.primary(context).withOpacity(0.4),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.mic_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ).animate()
                    .fadeIn(delay: 400.ms)
                    .scale(begin: const Offset(0.5, 0.5), curve: Curves.elasticOut),
                  
                  const SizedBox(height: 24),
                  
                  // Hint
                  Text(
                    'Toque 2x para sair',
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      color: Colors.white.withOpacity(0.2),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
