import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:forecast_app/models/transaction_item.dart';
import 'package:intl/intl.dart';

class CashFlowChart extends StatelessWidget {
  final List<TransactionItem> transactions;

  const CashFlowChart({super.key, required this.transactions});

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) return const SizedBox.shrink();

    return AspectRatio(
      aspectRatio: 1.70,
      child: Container(
        margin: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          color: Color(0xFF1E1E1E),
        ),
        child: Padding(
          padding: const EdgeInsets.only(
            right: 18,
            left: 12,
            top: 24,
            bottom: 12,
          ),
          child: LineChart(
            _mainData(),
          ),
        ),
      ),
    );
  }

  LineChartData _mainData() {
    List<FlSpot> spots = _calculateSpots();
    double minY = spots.map((e) => e.y).reduce((a, b) => a < b ? a : b);
    double maxY = spots.map((e) => e.y).reduce((a, b) => a > b ? a : b);
    
    // Add buffer
    minY -= (minY.abs() * 0.1);
    maxY += (maxY.abs() * 0.1);

    return LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (value) {
          return const FlLine(
            color: Colors.white10,
            strokeWidth: 1,
          );
        },
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30,
            interval: 1,
            getTitlesWidget: (value, meta) {
              int index = value.toInt();
              if (index >= 0 && index < spots.length) {
                 // Show roughly 5 labels
                 if (spots.length > 5 && index % (spots.length ~/ 5) != 0) return const SizedBox.shrink();
                 
                 // We don't have the date here easily unless we map index back to date list
                 // Simplified: Just shows index or we need a proper mapping logic.
                 // Let's keep it simple: Show day of month for the transaction at that index.
                 // Wait, spots are cumulative balances over time.
                 // We need to keep the sorted list.
                 return Text(
                   DateFormat('dd').format(_sortedByDate()[index].date),
                   style: const TextStyle(color: Color(0xff68737d), fontSize: 10),
                 );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              return Text(
                NumberFormat.compact(locale: 'pt_BR').format(value),
                style: const TextStyle(color: Color(0xff68737d), fontSize: 10),
              );
            },
            reservedSize: 42,
            interval: (maxY - minY) / 4,
          ),
        ),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border.all(color: const Color(0xff37434d)),
      ),
      minX: 0,
      maxX: (spots.length - 1).toDouble(),
      minY: minY,
      maxY: maxY,
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          gradient: const LinearGradient(
            colors: [Color(0xFF00C853), Color(0xFFB9F6CA)],
          ),
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              colors: [
                const Color(0xFF00C853).withOpacity(0.3),
                const Color(0xFFB9F6CA).withOpacity(0.0),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ],
    );
  }

  List<TransactionItem> _sortedByDate() {
    // Sort oldest to newest for the chart timeline
    final sorted = List<TransactionItem>.from(transactions);
    sorted.sort((a, b) => a.date.compareTo(b.date));
    return sorted;
  }

  List<FlSpot> _calculateSpots() {
    final sorted = _sortedByDate();
    double currentBalance = 0;
    List<FlSpot> spots = [];

    for (int i = 0; i < sorted.length; i++) {
      final item = sorted[i];
      if (item.isIncome) {
        currentBalance += item.amount;
      } else {
        currentBalance -= item.amount;
      }
      spots.add(FlSpot(i.toDouble(), currentBalance));
    }
    return spots;
  }
}
