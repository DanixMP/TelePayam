class AppConfig {
  const AppConfig._();

  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  static const demoMode = bool.fromEnvironment('DEMO_MODE');
  static const tvSample = bool.fromEnvironment('TV_SAMPLE');

  /// Keep in sync with the `version` field in `pubspec.yaml`.
  static const appVersion = '1.0.0+1';
}
