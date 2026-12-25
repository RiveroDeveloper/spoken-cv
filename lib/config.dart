/// Everything the build passes in with --dart-define or --dart-define-from-file.
class Config {
  static const elevenLabs = String.fromEnvironment('ELEVENLABS_API_KEY');
  static const openRouter = String.fromEnvironment('OPENROUTER_API_KEY');
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnon = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// The public demo skips accounts. Build with AUTH_DISABLED=false to ask for one.
  static const accounts =
      String.fromEnvironment('AUTH_DISABLED', defaultValue: 'true') != 'true';

  static const canHear = elevenLabs != '';
}
