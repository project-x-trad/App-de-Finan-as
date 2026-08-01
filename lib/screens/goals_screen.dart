import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/models/goal_model.dart';
import 'package:forecast_app/widgets/liquid_goal_card.dart';
import 'package:forecast_app/services/theme_provider.dart';

/// Goals Screen - V6 Soul Update (Cofres Líquidos)
/// Tela de metas com cards animados de líquido
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  // Metas mockadas (preparado para Firestore na V7)
  final List<Goal> _goals = [
    Goal(
      id: '1',
      title: 'Viagem para Europa',
      targetAmount: 15000,
      currentAmount: 8500,
      color: const Color(0xFF6C63FF),
      icon: 'travel',
    ),
    Goal(
      id: '2',
      title: 'Reserva de Emergência',
      targetAmount: 10000,
      currentAmount: 6200,
      color: const Color(0xFF00E676),
      icon: 'emergency',
    ),
    Goal(
      id: '3',
      title: 'Carro Novo',
      targetAmount: 50000,
      currentAmount: 12000,
      color: const Color(0xFFFF6B6B),
      icon: 'car',
    ),
    Goal(
      id: '4',
      title: 'Pós-Graduação',
      targetAmount: 8000,
      currentAmount: 7800,
      color: const Color(0xFF00D9FF),
      icon: 'education',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // Calcular total economizado
    final totalSaved = _goals.fold<double>(0, (sum, g) => sum + g.currentAmount);
    final totalTarget = _goals.fold<double>(0, (sum, g) => sum + g.targetAmount);
    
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
          'COFRES',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 4,
            color: AdaptiveColors.textPrimary(context),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.add_rounded, color: AdaptiveColors.primary(context)),
            onPressed: _showAddGoalDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Header com Total
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AdaptiveColors.primary(context).withOpacity(0.15),
                  AdaptiveColors.secondary(context).withOpacity(0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AdaptiveColors.primary(context).withOpacity(0.2)),
            ),
            child: Column(
              children: [
                Text(
                  'TOTAL ECONOMIZADO',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 4,
                    color: AdaptiveColors.textMuted(context),
                  ),
                ),
                const SizedBox(height: 12),
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [AdaptiveColors.primary(context), AdaptiveColors.secondary(context)],
                  ).createShader(bounds),
                  child: Text(
                    'R\$ ${totalSaved.toStringAsFixed(0)}',
                    style: GoogleFonts.inter(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'de R\$ ${totalTarget.toStringAsFixed(0)} em metas',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w300,
                    color: AdaptiveColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 16),
                // Barra de Progresso Total
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: totalSaved / totalTarget,
                    backgroundColor: Colors.white.withOpacity(0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(AdaptiveColors.primary(context)),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
          
          // Lista de Metas
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 100),
              itemCount: _goals.length,
              itemBuilder: (context, index) {
                return LiquidGoalCard(
                  goal: _goals[index],
                  onTap: () => _showGoalDetails(_goals[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  
  void _showAddGoalDialog() {
    // TODO: Implementar diálogo de adicionar meta (V7)
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Criação de metas disponível na V7',
          style: GoogleFonts.inter(color: Colors.white),
        ),
        backgroundColor: AdaptiveColors.primary(context),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
  
  void _showGoalDetails(Goal goal) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              goal.title,
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AdaptiveColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Faltam R\$ ${goal.remaining.toStringAsFixed(2)}',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AdaptiveColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Depósito disponível na V7', style: GoogleFonts.inter(color: Colors.white)),
                    backgroundColor: goal.color,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: goal.color,
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                'DEPOSITAR',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
