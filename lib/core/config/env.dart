/// Configuration d'environnement ScratchWin.
/// Remplacer les valeurs via --dart-define ou un fichier .env sécurisé.
class Env {
  Env._();

  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://your-project.supabase.co',
  );

  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'your-anon-key',
  );

  /// Mode démo : données locales sans backend réel.
  static const demoMode = bool.fromEnvironment(
    'DEMO_MODE',
    defaultValue: true,
  );

  static const appName = 'ScratchWin';
  static const countryCode = 'BF';
  static const defaultPhonePrefix = '+226';
}
