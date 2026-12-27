/// Values come from config.json:
/// flutter run --dart-define-from-file=config.json
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const webUrl = String.fromEnvironment('WEB_URL');

/// Without Supabase keys the app runs with sample data kept in memory.
const isDemo = supabaseUrl == '' || supabaseAnonKey == '';
