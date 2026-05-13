class AppConfig {
  // URL del servidor local (desarrollo)
  static const String _devServerIp = '172.17.26.171';
  static const String _devBaseUrl = 'http://$_devServerIp:5000';

  // URL del servidor en producción (Hugging Face Spaces)
  static const String _prodBaseUrl = 'https://joelete-psicologia-api.hf.space';

  // URL activa (Forzada a producción)
  static String get baseUrl => _prodBaseUrl;

  static String getBaseUrl() {
    return baseUrl;
  }
}
