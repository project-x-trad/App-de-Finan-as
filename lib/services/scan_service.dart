import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:universal_html/html.dart' as html;

class ScanService {
  
  /// Compresses an image file directly on the client using Canvas.
  /// Max Width: 1024px, Quality: 0.8 (JPEG).
  static Future<String> compressImage(html.File file) async {
    final completer = Completer<String>();
    
    final reader = html.FileReader();
    reader.readAsDataUrl(file);
    
    reader.onLoadEnd.listen((e) async {
      final img = html.ImageElement();
      img.src = reader.result as String;
      
      await img.onLoad.first;
      
      // Calculate new dimensions
      const int maxWidth = 1024;
      int newWidth = img.width!;
      int newHeight = img.height!;
      
      if (newWidth > maxWidth) {
        final double ratio = maxWidth / newWidth;
        newWidth = maxWidth;
        newHeight = (newHeight * ratio).round();
      }
      
      final canvas = html.CanvasElement(width: newWidth, height: newHeight);
      final ctx = canvas.context2D;
      
      // Draw resized image
      ctx.drawImageScaled(img, 0, 0, newWidth, newHeight);
      
      // Export as JPEG with 0.8 quality
      final compressedDataUrl = canvas.toDataUrl('image/jpeg', 0.8);
      completer.complete(compressedDataUrl);
    });
    
    reader.onError.listen((e) => completer.completeError("Compression Failed"));
    
    return completer.future;
  }

  /// Analyzes a receipt using the secure 'ai_oracle' Edge Function.
  /// Accepts a raw Base64 string.
  /// RETURNS: Map with extracted fields.
  static Future<Map<String, dynamic>> analyzeReceipt(String base64ImageRaw) async {
    // Cleanup prefix if present
    final String base64Image = base64ImageRaw.contains(',') 
        ? base64ImageRaw.split(',').last 
        : base64ImageRaw;
    
    try {
      final response = await Supabase.instance.client.functions.invoke(
        'ai_oracle',
        body: {
          'prompt': 'Analise este comprovante fiscal. Extraia os dados e retorne APENAS um JSON válido estrito (sem markdown) com: {"amount": double, "date": "YYYY-MM-DD", "title": "Nome do Estabelecimento", "category": "Categoria Sugerida"}',
          'imageBase64': base64Image,
        },
        method: HttpMethod.post,
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 60), onTimeout: () {
         throw TimeoutException('A análise demorou muito. Tente novamente ou insira manualmente.');
      });

      if (response.status != 200) {
        throw Exception('Function Error: ${response.status}');
      }

      final data = response.data; // Usually strict JSON map if Content-Type is application/json response
      
      // Edge function structure: { "result": "JSON_STRING" } or directly result
      // Based on my TS code: return { result: resultText }
      
      final resultText = data['result'] as String;
      
      // Sanitize response just in case
      final jsonString = resultText.replaceAll('```json', '').replaceAll('```', '').trim();
      
      return jsonDecode(jsonString) as Map<String, dynamic>;

    } catch (e) {
      debugPrint('Secure Scan Error: $e');
      throw Exception('Falha na análise segura: $e');
    }
  }
}
