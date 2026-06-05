class ApiConfig {
  // URL Production VPS
  static const String serverUrl = 'http://202.10.36.63';

  /// Ambil base URL (hardcoded untuk production)
  static Future<String> getBaseUrl() async {
    return serverUrl;
  }
}

