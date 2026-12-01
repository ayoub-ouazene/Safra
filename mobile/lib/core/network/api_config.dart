abstract final class ApiConfig {
  static const baseUrl = String.fromEnvironment(
    'SAFRA_API_URL',
    defaultValue: String.fromEnvironment(
      'SAFRA_API_BASE_URL',
      defaultValue: 'https://safra-woad.vercel.app/api/v1',
    ),
  );

  static const useApi = bool.fromEnvironment(
    'SAFRA_USE_API',
    defaultValue: true,
  );
}
