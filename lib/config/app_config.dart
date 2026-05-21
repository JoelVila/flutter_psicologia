class AppConfig {
  // URL del servidor local (desarrollo)
  static const String _devServerIp = '192.168.1.44';
  static const String _devBaseUrl = 'http://$_devServerIp:5000';

  // URL del servidor en producción (Hugging Face Spaces)
  static const String _prodBaseUrl = 'https://joelete-psicologia-api.hf.space';

  // URL activa (Producción - Hugging Face)
  static String get baseUrl => _prodBaseUrl;

  static String getBaseUrl() {
    return baseUrl;
  }
}
