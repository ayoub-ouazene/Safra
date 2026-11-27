abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'SAFRA_API_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );

  static const useApi = bool.fromEnvironment(
    'SAFRA_USE_API',
    defaultValue: false,
  );
}
