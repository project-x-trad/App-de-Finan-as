import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/theme_provider.dart';

/// Paywall Dialog - V7 Business Pack
/// Dialog bloqueante para visitantes
class PaywallDialog extends StatelessWidget {
  final VoidCallback onCreateAccount;
  final VoidCallback? onDismiss;
  
  const PaywallDialog({
    super.key,
    required this.onCreateAccount,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AdaptiveColors.surface(context),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AdaptiveColors.border(context)),
          boxShadow: [
            BoxShadow(
              color: AdaptiveColors.primary(context).withOpacity(0.2),
              blurRadius: 40,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ícone de Alerta
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AdaptiveColors.error(context).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: AdaptiveColors.error(context),
              ),
            ).animate().shake(hz: 3, delay: 300.ms),
            
            const SizedBox(height: 24),
            
            // Título
            Text(
              'Não perca seu fluxo!',
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AdaptiveColors.textPrimary(context),
              ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 200.ms),
            
            const SizedBox(height: 16),
            
            // Corpo
            Text(
              'Visitantes não salvam dados na nuvem. '
              'Crie sua conta Premium para acessar de qualquer lugar.',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AdaptiveColors.textSecondary(context),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 300.ms),
            
            const SizedBox(height: 32),
            
            // Botão Principal
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onCreateAccount,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AdaptiveColors.primary(context),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  'CRIAR CONTA AGORA',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),
            
            const SizedBox(height: 16),
            
            // Alternativa (se permitido)
            if (onDismiss != null)
              TextButton(
                onPressed: onDismiss,
                child: Text(
                  'Continuar como visitante',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: AdaptiveColors.textMuted(context),
                  ),
                ),
              ).animate().fadeIn(delay: 500.ms),
            
            // Aviso de perda de dados
            const SizedBox(height: 16),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: AdaptiveColors.error(context).withOpacity(0.7),
                ),
                const SizedBox(width: 6),
                Text(
                  'Dados serão perdidos ao fechar',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AdaptiveColors.error(context).withOpacity(0.7),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 600.ms),
          ],
        ),
      ).animate().scale(duration: 300.ms, curve: Curves.easeOutBack),
    );
  }
  
  /// Mostrar dialog
  static Future<void> show(BuildContext context, {required VoidCallback onCreateAccount}) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PaywallDialog(
        onCreateAccount: () {
          Navigator.pop(context);
          onCreateAccount();
        },
        onDismiss: () => Navigator.pop(context),
      ),
    );
  }
}
