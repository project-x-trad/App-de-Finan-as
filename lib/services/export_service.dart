import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:forecast_app/models/transaction_item.dart';
import 'package:universal_html/html.dart' as html;
import 'package:flutter/foundation.dart';

class ExportService {
  
  static Future<void> exportTransactionsToCsv(List<TransactionItem> transactions) async {
    final dateFormatter = DateFormat('dd/MM/yyyy');
    
    // 1. Prepare Data Header
    List<List<dynamic>> rows = [];
    rows.add([
      "Data",
      "Título",
      "Valor (R\$)",
      "Tipo",
      "Status",
      "Categoria",
      "Recorrência"
    ]);

    // 2. Map Transactions
    for (var tx in transactions) {
      rows.add([
        dateFormatter.format(tx.date),
        tx.title,
        tx.amount.toStringAsFixed(2).replaceAll('.', ','),
        tx.type == TransactionType.expense ? "Despesa" : "Receita",
        tx.status == TransactionStatus.realized ? "Realizado" : "Projetado",
        "Geral", // Category not in model v1
        "Não" // Recurrence not in model v1
      ]);
    }

    // 3. Convert to CSV String
    String csvData = const ListToCsvConverter().convert(rows);

    // 4. Trigger Download (Web)
    if (kIsWeb) {
      _downloadWeb(csvData, 'relatorio_financeiro_${DateFormat('ddMMyyyy').format(DateTime.now())}.csv');
    } else {
      // Future: Mobile implementation (Share/PathProvider)
      debugPrint("Export not implemented for mobile yet.");
    }
  }

  static void _downloadWeb(String content, String fileName) {
    // Encode content for Anchor Element
    final bytes = utf8.encode(content);
    final blob = html.Blob([bytes]);
    final url = html.Url.createObjectUrlFromBlob(blob);
    
    final anchor = html.AnchorElement(href: url)
      ..setAttribute("download", fileName)
      ..click(); // Click to download
      
    html.Url.revokeObjectUrl(url); // Cleanup
  }
}
