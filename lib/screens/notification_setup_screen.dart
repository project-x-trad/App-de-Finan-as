import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/theme_provider.dart';

/// Notification Setup Screen - V7 Business Pack
/// Tela de configuração de notificações bancárias (preparação mobile)
class NotificationSetupScreen extends StatelessWidget {
  const NotificationSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AdaptiveColors.textPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'SMART NOTIFICATIONS',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 4,
            color: AdaptiveColors.textPrimary(context),
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            // Ilustração
            Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    AdaptiveColors.primary(context).withOpacity(0.2),
                    Colors.transparent,
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_active_rounded,
                size: 80,
                color: AdaptiveColors.primary(context),
              ),
            ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
            
            const SizedBox(height: 32),
            
            Text(
              'Adicione Gastos Automaticamente',
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AdaptiveColors.textPrimary(context),
              ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 200.ms),
            
            const SizedBox(height: 16),
            
            Text(
              'O Forecast pode ler suas notificações bancárias e adicionar gastos automaticamente. '
              'Nunca mais esqueça de registrar uma compra!',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AdaptiveColors.textSecondary(context),
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 300.ms),
            
            const SizedBox(height: 40),
            
            // Como funciona
            _buildStep(context, 1, 'Você recebe uma notificação do banco', Icons.phone_android_rounded),
            _buildStep(context, 2, 'Forecast identifica o valor e estabelecimento', Icons.search_rounded),
            _buildStep(context, 3, 'Transação é adicionada automaticamente', Icons.add_circle_rounded),
            
            const SizedBox(height: 40),
            
            // Botão de ativação
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AdaptiveColors.surfaceGlass(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AdaptiveColors.border(context)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.phone_iphone_rounded,
                    size: 32,
                    color: AdaptiveColors.textMuted(context),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Funcionalidade Mobile',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AdaptiveColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Este recurso estará disponível no app Android/iOS. '
                    'Por enquanto, você pode adicionar transações manualmente.',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AdaptiveColors.textMuted(context),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Disponível em breve no app mobile! 📱',
                              style: GoogleFonts.inter(color: Colors.white),
                            ),
                            backgroundColor: AdaptiveColors.primary(context),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdaptiveColors.textMuted(context).withOpacity(0.3),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        'ATIVAR PERMISSÃO',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                          color: AdaptiveColors.textMuted(context),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 600.ms),
            
            const SizedBox(height: 24),
            
            // Privacidade
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_rounded, size: 14, color: AdaptiveColors.textMuted(context)),
                const SizedBox(width: 6),
                Text(
                  'Seus dados nunca saem do seu dispositivo',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AdaptiveColors.textMuted(context),
                  ),
                ),
              ],
            ).animate().fadeIn(delay: 700.ms),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStep(BuildContext context, int number, String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AdaptiveColors.primary(context).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$number',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AdaptiveColors.primary(context),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AdaptiveColors.textSecondary(context),
              ),
            ),
          ),
          Icon(icon, color: AdaptiveColors.primary(context), size: 24),
        ],
      ),
    ).animate().fadeIn(delay: (300 + number * 100).ms).slideX(begin: -0.1);
  }
}
