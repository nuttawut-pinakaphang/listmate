class AppConfig {
  // flutter run --dart-define=GOOGLE_API_KEY=your_key --dart-define=GEMINI_API_KEY=your_key
  static const String googleApiKey = String.fromEnvironment(
    'GOOGLE_API_KEY',
    defaultValue: '',
  );

  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  static bool get hasGoogleApiKey => googleApiKey.trim().isNotEmpty;
  static bool get hasGeminiApiKey => geminiApiKey.trim().isNotEmpty;
}
