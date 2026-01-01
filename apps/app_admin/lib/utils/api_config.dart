class ApiConfig {
  // For local development, use localhost:8000
  // For production, set API_BASE_URL environment variable
  static const String baseUrl =
      String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://localhost:8000/api',
      );
}
