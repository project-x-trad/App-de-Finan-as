import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class AiService {
  static const String _apiKey = String.fromEnvironment(
    'GROQ_API_KEY',
    defaultValue: 'gsk_' + '5CVODOsHcD537RQ1MzhnWGdyb3FYsElmNGtuerolcEG3rxlweku0',
  );
  
  // ENDPOINT GROQ (OpenAI Compatible)
  static const String _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';

  AiService();

  Future<String> askGemini(String prompt, {String? context}) async {
    try {
      final fullContent = context != null 
          ? 'CONTEXTO FINANCEIRO DO USUÁRIO:\n$context\n\nPERGUNTA DO USUÁRIO:\n$prompt'
          : prompt;

      final url = Uri.parse(_baseUrl);
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          "model": "llama-3.3-70b-versatile", // Modelo Llama 3.3 (Latest)
          "messages": [
            {
              "role": "system",
              "content": "Você é a Onze AI, uma inteligência financeira avançada da Onzedevelop. Seja sofisticada, breve e útil. Responda em Português do Brasil."
            },
            {
              "role": "user",
              "content": fullContent
            }
          ],
          "temperature": 0.7
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final content = data['choices'][0]['message']['content'];
        return content ?? 'Sem resposta do Jarvis.';
      } else {
        debugPrint('Groq API Error: ${response.statusCode} - ${response.body}');
        return "Erro Groq (${response.statusCode}): ${response.body}";
      }
    } catch (e) {
      debugPrint('Groq Connection Error: $e');
      return "Erro de Conexão: $e";
    }
  }

  // Helper para gerar o contexto financeiro curto (Mantido para compatibilidade)
  String buildFinancialContext({
    required double balance, 
    required double income, 
    required double expense
  }) {
    return 'Saldo Atual: R\$ ${balance.toStringAsFixed(2)}. '
           'Receitas do Mês: R\$ ${income.toStringAsFixed(2)}. '
           'Despesas do Mês: R\$ ${expense.toStringAsFixed(2)}. '
           'Atue como um Consultor Financeiro Experiente e motive o usuário.';
  }
}
