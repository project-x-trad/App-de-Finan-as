import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:math';

/// Money Stories - V6 Soul Update
/// Tela FullScreen paginada com insights financeiros
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Consumer<TransactionService>(
        builder: (context, service, _) {
          return Stack(
            children: [
              // PageView com 3 páginas
              PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                children: [
                  _buildWeeklySummary(context, service),
                  _buildBiggestExpense(context, service),
                  _buildMotivation(context, service),
                ],
              ),
              
              // Indicadores de Página
              Positioned(
                top: 60,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _currentPage == index ? 24 : 8,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _currentPage == index 
                          ? AdaptiveColors.primary(context) 
                          : AdaptiveColors.textMuted(context).withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  }),
                ),
              ),
              
              // Botão Fechar
              Positioned(
                top: 48,
                right: 20,
                child: IconButton(
                  icon: Icon(Icons.close, color: AdaptiveColors.textPrimary(context)),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              
              // Instruções de Navegação
              Positioned(
                bottom: 40,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    'Deslize para explorar',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w300,
                      color: AdaptiveColors.textMuted(context),
                    ),
                  ).animate(onPlay: (c) => c.repeat(reverse: true))
                    .fadeIn(duration: 1000.ms)
                    .then()
                    .fadeOut(duration: 1000.ms),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
  
  /// Page 1: Resumo da Semana
  Widget _buildWeeklySummary(BuildContext context, TransactionService service) {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    
    // Calcular gastos da semana
    double gastosSemanais = 0;
    int totalTransacoes = 0;
    
    for (var t in service.transactions) {
      if (t.date.isAfter(weekAgo) && !t.isIncome) {
        gastosSemanais += t.amount;
        totalTransacoes++;
      }
    }
    
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 48,
              color: AdaptiveColors.primary(context),
            ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
            
            const SizedBox(height: 32),
            
            Text(
              'RESUMO DA SEMANA',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 4,
                color: AdaptiveColors.textMuted(context),
              ),
            ).animate().fadeIn(delay: 200.ms),
            
            const SizedBox(height: 24),
            
            ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: [AdaptiveColors.primary(context), AdaptiveColors.secondary(context)],
              ).createShader(bounds),
              child: Text(
                formatter.format(gastosSemanais),
                style: GoogleFonts.inter(
                  fontSize: 48,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ).animate().fadeIn(delay: 400.ms).scale(begin: const Offset(0.8, 0.8)),
            
            const SizedBox(height: 8),
            
            Text(
              'gastos em $totalTransacoes transações',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w300,
                color: AdaptiveColors.textSecondary(context),
              ),
            ).animate().fadeIn(delay: 600.ms),
          ],
        ),
      ),
    );
  }
  
  /// Page 2: Maior Gasto
  Widget _buildBiggestExpense(BuildContext context, TransactionService service) {
    final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    
    // Encontrar maior gasto
    var maiorGasto = service.transactions
      .where((t) => !t.isIncome)
      .toList();
    
    maiorGasto.sort((a, b) => b.amount.compareTo(a.amount));
    
    final maior = maiorGasto.isNotEmpty ? maiorGasto.first : null;
    
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AdaptiveColors.error(context).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.trending_down_rounded,
                size: 64,
                color: AdaptiveColors.error(context),
              ),
            )
            .animate()
            .scale(duration: 600.ms, curve: Curves.elasticOut)
            .shake(hz: 2, delay: 600.ms),
            
            const SizedBox(height: 32),
            
            Text(
              'MAIOR GASTO',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 4,
                color: AdaptiveColors.error(context),
              ),
            ).animate().fadeIn(delay: 200.ms),
            
            const SizedBox(height: 24),
            
            if (maior != null) ...[
              Text(
                maior.title,
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: AdaptiveColors.textPrimary(context),
                ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 400.ms),
              
              const SizedBox(height: 12),
              
              Text(
                formatter.format(maior.amount),
                style: GoogleFonts.inter(
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  color: AdaptiveColors.error(context),
                ),
              ).animate().fadeIn(delay: 600.ms).scale(begin: const Offset(0.8, 0.8)),
            ] else
              Text(
                'Nenhum gasto registrado',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: AdaptiveColors.textMuted(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  /// Page 3: Previsão com Motivação
  Widget _buildMotivation(BuildContext context, TransactionService service) {
    final saldo = service.currentBalance;
    final isPositive = saldo >= 0;
    
    final mensagens = isPositive
      ? [
          'Você está no caminho certo! 🚀',
          'Continue assim, você é disciplinado!',
          'Seus hábitos financeiros são incríveis!',
        ]
      : [
          'Vamos reverter isso juntos! 💪',
          'Cada dia é uma nova chance.',
          'Pequenas mudanças, grandes resultados.',
        ];
    
    final mensagem = mensagens[Random().nextInt(mensagens.length)];
    
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    (isPositive ? AdaptiveColors.secondary(context) : AdaptiveColors.primary(context)).withOpacity(0.2),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Icon(
                isPositive ? Icons.emoji_emotions_rounded : Icons.psychology_rounded,
                size: 80,
                color: isPositive ? AdaptiveColors.secondary(context) : AdaptiveColors.primary(context),
              ),
            ).animate().scale(duration: 800.ms, curve: Curves.elasticOut),
            
            const SizedBox(height: 32),
            
            Text(
              'MOTIVAÇÃO',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 4,
                color: isPositive ? AdaptiveColors.secondary(context) : AdaptiveColors.primary(context),
              ),
            ).animate().fadeIn(delay: 200.ms),
            
            const SizedBox(height: 24),
            
            Text(
              mensagem,
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: AdaptiveColors.textPrimary(context),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 400.ms),
            
            const SizedBox(height: 48),
            
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: isPositive ? AdaptiveColors.secondary(context) : AdaptiveColors.primary(context),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                'CONTINUAR',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                  color: Colors.white,
                ),
              ),
            ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.5),
          ],
        ),
      ),
    );
  }
}
