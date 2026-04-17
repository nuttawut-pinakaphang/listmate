class AppConfig {
  // Inject at build/run time:
  // flutter run --dart-define=GOOGLE_PLACES_API_KEY=your_key
  static const String googlePlacesApiKey = String.fromEnvironment(
    'GOOGLE_PLACES_API_KEY',
    defaultValue: '',
  );

  static bool get hasGooglePlacesApiKey => googlePlacesApiKey.trim().isNotEmpty;
}
