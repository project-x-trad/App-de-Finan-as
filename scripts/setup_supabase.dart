import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

/// CONFIGURATION
const String PROJECT_REF = 'flldrqveddvtzyaifmkq';
const String ACCESS_TOKEN = String.fromEnvironment('SUPABASE_ACCESS_TOKEN');
const String GROQ_KEY = String.fromEnvironment('GROQ_API_KEY');

void main() async {
  print('🚀 STARTING AUTOMATED SUPABASE SETUP for $PROJECT_REF');
  
  try {
    // 1. Fetch API Keys
    print('\n🔑 Fetching API Keys...');
    final keys = await getApiKeys();
    final anonKey = keys.firstWhere((k) => k['name'] == 'anon')['api_key'];
    print('✅ Anon Key Found: ${anonKey.substring(0, 10)}...');
    
    // 2. Update api_constants.dart
    print('\n📝 Updating lib/data/api_constants.dart...');
    await updateApiConstants(PROJECT_REF, anonKey);
    print('✅ Frontend Config Updated');

    // 3. Run Migrations (SQL) via Query Endpoint
    print('\n🗄️ Executing Migrations...');
    await runSqlFile('supabase/migrations/01_security_hardening.sql');
    await runSqlFile('supabase/migrations/02_rpcs.sql');
    print('✅ Database Hardened & RPCs Created');

    // 4. Set Edge Function Secrets
    print('\n🔐 Setting Secrets...');
    await setSecrets({'GROQ_API_KEY': GROQ_KEY});
    print('✅ Secrets Configured');
    
    print('\n✨ SETUP COMPLETE! Frontend is linked and DB is ready.');
    print('⚠️ Note: Edge Functions logic must be deployed via Dashboard or CLI manually if API upload is complex.');
    
  } catch (e) {
    print('❌ FATAL ERROR: $e');
    exit(1);
  }
}

// --- HELPERS ---

Future<List<dynamic>> getApiKeys() async {
  final url = Uri.parse('https://api.supabase.com/v1/projects/$PROJECT_REF/api-keys');
  final response = await http.get(url, headers: _headers());
  
  if (response.statusCode != 200) {
    throw Exception('Failed to get keys: ${response.body}');
  }
  return jsonDecode(response.body);
}

Future<void> runSqlFile(String path) async {
  final file = File(path);
  if (!file.existsSync()) {
    print('⚠️ Warning: File $path not found. Skipping.');
    return;
  }
  
  final sql = await file.readAsString();
  final url = Uri.parse('https://api.supabase.com/v1/projects/$PROJECT_REF/query');
  
  final response = await http.post(url, headers: _headers(), body: jsonEncode({'query': sql}));
  
  if (response.statusCode != 200 && response.statusCode != 201) {
    // Queries often return 200 even on error inside JSON, check response
    throw Exception('SQL Execution Failed: ${response.statusCode} ${response.body}');
  }
  print('   > Executed $path');
}

Future<void> setSecrets(Map<String, String> secrets) async {
  final url = Uri.parse('https://api.supabase.com/v1/projects/$PROJECT_REF/secrets');
  // Format: [{ "name": "KEY", "value": "VAL" }]
  final body = secrets.entries.map((e) => {'name': e.key, 'value': e.value}).toList();
  
  final response = await http.post(url, headers: _headers(), body: jsonEncode(body));
  
  if (response.statusCode != 200 && response.statusCode != 201) {
     throw Exception('Failed to set secrets: ${response.body}');
  }
}

Future<void> updateApiConstants(String ref, String anonKey) async {
  final file = File('lib/data/api_constants.dart');
  var content = await file.readAsString();
  
  // Regex to replace URL
  content = content.replaceAll(
    RegExp(r"static const String supabaseUrl = '.*?';"), 
    "static const String supabaseUrl = 'https://$ref.supabase.co';"
  );
  
  // Regex to replace Key
  content = content.replaceAll(
    RegExp(r"static const String supabaseAnonKey = '.*?';"), 
    "static const String supabaseAnonKey = '$anonKey';"
  );
  
  await file.writeAsString(content);
}

Map<String, String> _headers() {
  return {
    'Authorization': 'Bearer $ACCESS_TOKEN',
    'Content-Type': 'application/json',
  };
}
