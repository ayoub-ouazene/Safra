import 'environment.dart';

/// Immutable runtime configuration for a Safra build.
final class AppConfig {
  const AppConfig({required this.apiBaseUrl, required this.environment});

  final Uri apiBaseUrl;
  final AppEnvironment environment;

  static final development = AppConfig(
    apiBaseUrl: Uri.parse('http://localhost:8000/api/v1'),
    environment: AppEnvironment.development,
  );
}
