import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
// GoogleFonts removed
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:forecast_app/services/privacy_service.dart';

class SummaryHeader extends StatelessWidget {
  final double currentBalance;
  final double projectedBalance;

  const SummaryHeader({
    super.key,
    required this.currentBalance,
    required this.projectedBalance,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 240,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          _buildRealCard(context).animate().fadeIn(duration: 600.ms).slideX(begin: -0.2, end: 0),
          const SizedBox(width: 16),
          _buildProjectedCard(context).animate().fadeIn(duration: 600.ms, delay: 200.ms).slideX(begin: 0.2, end: 0),
        ],
      ),
    );
  }

  Widget _buildRealCard(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final isPrivacy = Provider.of<PrivacyService>(context).isPrivacyMode;
    final formatCurrency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Container(
      width: 320,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [primary, primary.withOpacity(0.4), Colors.black],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(Icons.nfc, color: Colors.white.withOpacity(0.5), size: 30),
              Icon(Icons.spa, color: Colors.white.withOpacity(0.8), size: 30), // Organic icon
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saldo Disponível',
                style: TextStyle(
                  color: isPrivacy ? Colors.white : Colors.white70,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isPrivacy ? 'R\$ ****' : formatCurrency.format(currentBalance),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('**** 8842', style: TextStyle(fontFamily: 'RobotoMono', color: Colors.white70)),
              Text('REAL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildProjectedCard(BuildContext context) {
    final theme = Theme.of(context);
    final isPrivacy = Provider.of<PrivacyService>(context).isPrivacyMode;
    final formatCurrency = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final isLight = theme.brightness == Brightness.light;

    // Harmonization:
    // Light: Light Tinted Glass (Primary 10%) with darker text.
    // Dark: Dark Glass (Grey 50%) with white text.
    final bgColor = isLight 
        ? theme.colorScheme.primary.withOpacity(0.1) 
        : const Color(0xFF1E1E1E).withOpacity(0.5);
    
    final textColor = isLight ? theme.colorScheme.onSurface : Colors.white;
    final subTextColor = isLight ? theme.colorScheme.onSurface.withOpacity(0.6) : Colors.white.withOpacity(0.5);

    return Container(
      width: 300, 
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isLight ? theme.colorScheme.primary.withOpacity(0.2) : Colors.white.withOpacity(0.1), 
          width: 1
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(Icons.blur_on, color: subTextColor, size: 30),
              Icon(Icons.timeline, color: theme.colorScheme.tertiary, size: 30),
            ],
          ),
           Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Previsão (Fim do Mês)',
                style: TextStyle(
                  color: subTextColor,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isPrivacy ? 'R\$ ****' : formatCurrency.format(projectedBalance),
                style: TextStyle(
                  color: textColor, // Clear text
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Text(
            'FUTURO', 
            style: TextStyle(
              color: subTextColor.withOpacity(isLight ? 0.3 : 0.3), 
              fontWeight: FontWeight.bold
            )
          ),
        ],
      ),
    );
  }
}
