import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:forecast_app/services/auth_service.dart';
import 'package:forecast_app/services/config_service.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:provider/provider.dart';

/// Subscription Screen - V13 Dynamic Pricing
/// Preços dinâmicos do Firestore (system/config)
class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});
  
  String _formatPrice(double price) {
    final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    return formatter.format(price);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ConfigService>(
      builder: (context, configService, _) {
        // V13: Preços dinâmicos do Firestore
        final soloPrice = configService.soloPrice;
        final duoPrice = configService.duoPrice;
        final promoText = configService.promoText;
        
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.close, color: AdaptiveColors.textPrimary(context)),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'PREMIUM',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 4,
                color: AdaptiveColors.textPrimary(context),
              ),
            ),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Header
                Icon(
                  Icons.workspace_premium_rounded,
                  size: 64,
                  color: AdaptiveColors.primary(context),
                ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
                
                const SizedBox(height: 16),
                
                Text(
                  'Desbloqueie o Potencial',
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AdaptiveColors.textPrimary(context),
                  ),
                ).animate().fadeIn(delay: 200.ms),
                
                const SizedBox(height: 8),
                
                Text(
                  'Escolha o plano ideal para você',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w300,
                    color: AdaptiveColors.textMuted(context),
                  ),
                ).animate().fadeIn(delay: 300.ms),
                
                // V13: Promo Text dinâmico
                if (promoText.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.amber, Colors.orange],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🎉', style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 8),
                        Text(
                          promoText,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 350.ms).shimmer(duration: 2.seconds),
                ],
                
                const SizedBox(height: 40),
                
                // Card Solo - V13: Preço dinâmico
                _buildPlanCard(
                  context,
                  title: 'SOLO',
                  price: _formatPrice(soloPrice),
                  period: '/mês',
                  description: 'Para você dominar suas finanças.',
                  features: [
                    'Cloud Save ilimitado',
                    'Comandos de voz ilimitados',
                    'Insights avançados',
                    'Sem anúncios',
                  ],
                  color: AdaptiveColors.primary(context),
                  onSubscribe: () => _subscribe(context, isDuo: false),
                ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.1),
                
                const SizedBox(height: 20),
                
                // Card Duo - V13: Preço dinâmico
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildPlanCard(
                      context,
                      title: 'DUO',
                      price: _formatPrice(duoPrice),
                      period: '/mês',
                      description: 'Para crescerem juntos.',
                      features: [
                        'Tudo do plano Solo',
                        'Contas conectadas',
                        'Visão unificada [Nós]',
                        'Metas compartilhadas',
                      ],
                      color: AdaptiveColors.secondary(context),
                      onSubscribe: () => _subscribe(context, isDuo: true),
                      isPopular: true,
                    ),
                    Positioned(
                      top: -12,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AdaptiveColors.secondary(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'MAIS POPULAR',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ).animate().fadeIn(delay: 500.ms).slideX(begin: 0.1),
                
                const SizedBox(height: 40),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_user_rounded, color: AdaptiveColors.secondary(context), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '7 dias de garantia',
                      style: GoogleFonts.inter(
                        fontSize: 12,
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
      },
    );
  }
  
  Widget _buildPlanCard(
    BuildContext context, {
    required String title,
    required String price,
    required String period,
    required String description,
    required List<String> features,
    required Color color,
    required VoidCallback onSubscribe,
    bool isPopular = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isPopular ? color : color.withOpacity(0.3),
          width: isPopular ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 4, color: color),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(price, style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w700, color: AdaptiveColors.textPrimary(context))),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(period, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w300, color: AdaptiveColors.textMuted(context))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(description, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400, color: AdaptiveColors.textSecondary(context))),
          const SizedBox(height: 20),
          ...features.map((f) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: color, size: 18),
                const SizedBox(width: 8),
                Text(f, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w400, color: AdaptiveColors.textSecondary(context))),
              ],
            ),
          )),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onSubscribe,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text('ASSINAR AGORA', style: GoogleFonts.inter(fontWeight: FontWeight.w600, letterSpacing: 2, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
  
  void _subscribe(BuildContext context, {required bool isDuo}) {
    final auth = Provider.of<AuthService>(context, listen: false);
    auth.activatePremium(isDuo: isDuo);
    HapticFeedback.heavyImpact();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isDuo ? 'Plano DUO ativado! 🎉' : 'Plano SOLO ativado! 🎉',
          style: GoogleFonts.inter(color: Colors.white),
        ),
        backgroundColor: isDuo ? AdaptiveColors.secondary(context) : AdaptiveColors.primary(context),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    
    Navigator.pop(context);
  }
}
