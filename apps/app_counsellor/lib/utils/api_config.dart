class ApiConfig {
  static const String baseUrl =
      String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://soulsupport-vp8l.onrender.com',
      );
}
