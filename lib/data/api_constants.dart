class ApiConstants {
  // Supabase Configuration - Active Project: flldrqveddvtzyaifmkq
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://flldrqveddvtzyaifmkq.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImZsbGRycXZlZGR2dHp5YWlmbWtxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODQ2NzM1MzMsImV4cCI6MjEwMDI0OTUzM30.-11YrOoFSg5GgEuqXu63EW9M7rxfjLfkb43eaqGqojk',
  );

  // AI Service is handled via direct Groq API client in AiService.
}
