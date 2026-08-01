import 'package:flutter/material.dart';
import 'package:forecast_app/mock_google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:forecast_app/services/transaction_service.dart';

class BattleBarWidget extends StatelessWidget {
  const BattleBarWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Provider.of<TransactionService>(context);
    
    // Only show if Joint View is active
    if (!service.isJointView) return const SizedBox.shrink();

    final userExpense = service.userExpenseAmount;
    final partnerExpense = service.partnerExpenseAmount;
    final total = userExpense + partnerExpense;

    if (total == 0) return const SizedBox.shrink();

    final userPct = (userExpense / total);
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Você: R\$ ${userExpense.toStringAsFixed(0)}", style: GoogleFonts.inter(fontSize: 12, color: Colors.white70)),
              Text("Parceiro(a): R\$ ${partnerExpense.toStringAsFixed(0)}", style: GoogleFonts.inter(fontSize: 12, color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: LinearProgressIndicator(
                value: userPct,
                backgroundColor: Colors.pinkAccent, // Partner Color
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blueAccent), // User Color
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Quem está gastando mais?",
            style: GoogleFonts.inter(fontSize: 10, color: Colors.white30, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
