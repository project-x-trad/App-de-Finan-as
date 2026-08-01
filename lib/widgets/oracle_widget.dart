import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:forecast_app/services/theme_provider.dart';
import 'package:forecast_app/services/transaction_service.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

/// O Oráculo - V6 Soul Update
/// Previsão inteligente de fim de mês baseada em gastos médios
class OracleWidget extends StatelessWidget {
  const OracleWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionService>(
      builder: (context, service, _) {
        final previsao = _calcularPrevisao(service);
        final isPositive = previsao >= 0;
        final formatter = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
        
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isPositive
                ? [AdaptiveColors.secondary(context).withOpacity(0.1), AdaptiveColors.secondary(context).withOpacity(0.05)]
                : [AdaptiveColors.error(context).withOpacity(0.1), AdaptiveColors.error(context).withOpacity(0.05)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isPositive 
                ? AdaptiveColors.secondary(context).withOpacity(0.3)
                : AdaptiveColors.error(context).withOpacity(0.3),
            ),
          ),
          child: Row(
            children: [
              // Ícone
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (isPositive ? AdaptiveColors.secondary(context) : AdaptiveColors.error(context)).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isPositive ? Icons.trending_up_rounded : Icons.warning_amber_rounded,
                  color: isPositive ? AdaptiveColors.secondary(context) : AdaptiveColors.error(context),
                  size: 24,
                ),
              ),
              
              const SizedBox(width: 16),
              
              // Texto
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPositive ? 'PREVISÃO' : 'ATENÇÃO',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                        color: isPositive ? AdaptiveColors.secondary(context) : AdaptiveColors.error(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: AdaptiveColors.textSecondary(context),
                        ),
                        children: [
                          const TextSpan(text: 'Nesse ritmo, você termina o mês com '),
                          TextSpan(
                            text: formatter.format(previsao.abs()),
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              color: isPositive ? AdaptiveColors.secondary(context) : AdaptiveColors.error(context),
                            ),
                          ),
                          TextSpan(text: isPositive ? '' : ' negativos'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 600.ms, delay: 300.ms).slideY(begin: 0.2);
      },
    );
  }
  
  double _calcularPrevisao(TransactionService service) {
    final now = DateTime.now();
    final diasNoMes = DateTime(now.year, now.month + 1, 0).day;
    final diasRestantes = diasNoMes - now.day;
    
    // Pegar transações do mês atual
    final transacoesDoMes = service.transactions.where((t) {
      return t.date.month == now.month && t.date.year == now.year;
    }).toList();
    
    // Calcular gastos totais até agora
    double gastosAteAgora = 0;
    for (var t in transacoesDoMes) {
      if (!t.isIncome) {
        gastosAteAgora += t.amount;
      }
    }
    
    // Média diária de gastos
    final diasPassados = now.day > 0 ? now.day : 1;
    final mediaDiaria = gastosAteAgora / diasPassados;
    
    // Previsão: Saldo atual - (média diária * dias restantes)
    final saldoAtual = service.currentBalance;
    final previsao = saldoAtual - (mediaDiaria * diasRestantes);
    
    return previsao;
  }
}
