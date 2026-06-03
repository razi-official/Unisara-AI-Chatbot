class Constants {
  static const String apiBaseUrl = String.fromEnvironment(
    'UNISARA_API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );
}
