class AppConfig {
  // Inject at build/run time:
  // flutter run --dart-define=GOOGLE_API_KEY=your_key
  static const String googleApiKey = String.fromEnvironment(
    'GOOGLE_API_KEY',
    defaultValue: '',
  );

  static bool get hasGoogleApiKey => googleApiKey.trim().isNotEmpty;
}
