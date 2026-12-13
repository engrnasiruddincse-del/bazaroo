/// Environment-based configuration.
///
/// Run with `--dart-define=APP_ENV=production --dart-define=API_BASE_URL=...`
/// once a Django REST Framework backend exists. In `demo` mode every
/// repository is served from local mock data.
enum AppEnvironment { demo, staging, production }

class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.useMockData,
  });

  final AppEnvironment environment;
  final String apiBaseUrl;
  final bool useMockData;

  bool get isDemo => environment == AppEnvironment.demo;

  /// Demo OTP – only valid while [useMockData] is true.
  static const String demoOtp = '123456';

  factory AppConfig.fromEnvironment() {
    const env = String.fromEnvironment('APP_ENV', defaultValue: 'demo');
    const baseUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://api.bazaroo.com.bd/api/v1',
    );
    final environment = AppEnvironment.values.firstWhere(
      (e) => e.name == env,
      orElse: () => AppEnvironment.demo,
    );
    return AppConfig(
      environment: environment,
      apiBaseUrl: baseUrl,
      useMockData: environment == AppEnvironment.demo,
    );
  }
}
