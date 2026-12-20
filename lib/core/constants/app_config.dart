
/// Public project settings, supplied at build time with
/// `--dart-define-from-file=config/dev.json`.
///
/// Only the Supabase URL and publishable key belong here.
/// Never put a secret or service_role key in the app.
class AppConfig {
  AppConfig._();

  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL');

  static const String supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isConfigured =>
      supabaseUrl.startsWith('https://') &&
      supabasePublishableKey.isNotEmpty;
}
