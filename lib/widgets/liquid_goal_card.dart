import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/models/goal_model.dart';
import 'package:intl/intl.dart';

/// Liquid Goal Card - V6 Soul Update
/// Card com formato de copo e animação de onda líquida
class LiquidGoalCard extends StatefulWidget {
  final Goal goal;
  final VoidCallback? onTap;
  
  const LiquidGoalCard({
    super.key,
    required this.goal,
    this.onTap,
  });

  @override
  State<LiquidGoalCard> createState() => _LiquidGoalCardState();
}

class _LiquidGoalCardState extends State<LiquidGoalCard> with SingleTickerProviderStateMixin {
  late AnimationController _waveController;
  
  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }
  
  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final percentText = '${(widget.goal.progress * 100).toInt()}%';
    
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: widget.goal.color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  // Ícone
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: widget.goal.color.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getIcon(widget.goal.icon),
                      color: widget.goal.color,
                      size: 24,
                    ),
                  ),
                  
                  const SizedBox(width: 16),
                  
                  // Título e Progresso
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.goal.title,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatter.format(widget.goal.currentAmount)} de ${formatter.format(widget.goal.targetAmount)}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w300,
                            color: Colors.white.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Porcentagem
                  Text(
                    percentText,
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: widget.goal.color,
                    ),
                  ),
                ],
              ),
            ),
            
            // Copo com Líquido Animado
            SizedBox(
              height: 160,
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
                child: Stack(
                  children: [
                    // Fundo do copo
                    Container(
                      color: Colors.white.withOpacity(0.02),
                    ),
                    
                    // Líquido animado
                    AnimatedBuilder(
                      animation: _waveController,
                      builder: (context, child) {
                        return CustomPaint(
                          size: const Size(double.infinity, 160),
                          painter: WavePainter(
                            progress: widget.goal.progress,
                            wavePhase: _waveController.value * 2 * pi,
                            color: widget.goal.color,
                          ),
                        );
                      },
                    ),
                    
                    // Overlay de brilho
                    Positioned(
                      left: 20,
                      top: 20,
                      child: Container(
                        width: 30,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withOpacity(0.2),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
    );
  }
  
  IconData _getIcon(String? icon) {
    switch (icon) {
      case 'travel': return Icons.flight_rounded;
      case 'car': return Icons.directions_car_rounded;
      case 'home': return Icons.home_rounded;
      case 'education': return Icons.school_rounded;
      case 'emergency': return Icons.medical_services_rounded;
      case 'gift': return Icons.card_giftcard_rounded;
      default: return Icons.savings_rounded;
    }
  }
}

/// Wave Painter - Onda líquida animada
class WavePainter extends CustomPainter {
  final double progress;
  final double wavePhase;
  final Color color;
  
  WavePainter({
    required this.progress,
    required this.wavePhase,
    required this.color,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withOpacity(0.6),
          color.withOpacity(0.9),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    
    final path = Path();
    final waveHeight = 8.0;
    final fillY = size.height * (1 - progress);
    
    path.moveTo(0, size.height);
    path.lineTo(0, fillY);
    
    // Desenhar onda
    for (double x = 0; x <= size.width; x += 1) {
      final y = fillY + sin((x / size.width * 4 * pi) + wavePhase) * waveHeight;
      path.lineTo(x, y);
    }
    
    path.lineTo(size.width, size.height);
    path.close();
    
    canvas.drawPath(path, paint);
    
    // Segunda onda (mais clara)
    final paint2 = Paint()
      ..color = color.withOpacity(0.3);
    
    final path2 = Path();
    path2.moveTo(0, size.height);
    path2.lineTo(0, fillY + 5);
    
    for (double x = 0; x <= size.width; x += 1) {
      final y = fillY + 5 + sin((x / size.width * 3 * pi) + wavePhase + pi) * (waveHeight * 0.6);
      path2.lineTo(x, y);
    }
    
    path2.lineTo(size.width, size.height);
    path2.close();
    
    canvas.drawPath(path2, paint2);
  }
  
  @override
  bool shouldRepaint(covariant WavePainter oldDelegate) {
    return oldDelegate.wavePhase != wavePhase || oldDelegate.progress != progress;
  }
}
