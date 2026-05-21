import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:psicologia_app/models/user.dart';
import 'package:psicologia_app/services/api_service.dart';
import 'package:psicologia_app/services/notification_service.dart';

class AuthProvider with ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _perfil;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;
  Map<String, dynamic>? get perfil => _perfil;
  String? get token => _user?.token;
  String? get role => _user?.userType;

  AuthProvider() {
    _loadUserFromStorage();
  }

  // Cargar usuario desde SharedPreferences
  Future<void> _loadUserFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final userType = prefs.getString('userType');
      final email = prefs.getString('email');
      String? userId = prefs.getString('userId');
      final nombre = prefs.getString('nombre');

      if (token != null && userType != null && email != null) {
        // Intentar recuperar el ID del token si falta en storage
        if (userId == null || userId == 'null') {
          userId = _extractIdFromToken(token);
        }

        _user = User(
          id: userId,
          email: email,
          userType: userType,
          token: token,
          nombre: nombre,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading user: $e');
    }
  }

  // Extraer ID del JWT (Flask-JWT-Extended usa la clave 'sub')
  String? _extractIdFromToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      String payload = parts[1];
      // Normalizar padding
      int paddingCount = 4 - (payload.length % 4);
      if (paddingCount != 4) {
        payload += '=' * paddingCount;
      }

      final String decoded = utf8.decode(base64Url.decode(payload));
      final dynamic sub = jsonDecode(decoded)['sub'];

      if (sub is Map) {
        return sub['id']?.toString();
      } else if (sub is String) {
        try {
          final Map<String, dynamic> subMap = jsonDecode(sub);
          return subMap['id']?.toString();
        } catch (_) {
          return sub; // Si es un ID simple
        }
      }
    } catch (e) {
      debugPrint('Error al extraer ID del token: $e');
    }
    return null;
  }

  // Guardar usuario en SharedPreferences
  Future<void> _saveUserToStorage(User user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', user.token ?? '');
      await prefs.setString('userType', user.userType);
      await prefs.setString('email', user.email);
      if (user.id != null) {
        await prefs.setString('userId', user.id!);
      }
      if (user.nombre != null) {
        await prefs.setString('nombre', user.nombre!);
      }
    } catch (e) {
      debugPrint('Error saving user: $e');
    }
  }

  // Login Paciente
  Future<bool> loginPaciente(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      debugPrint('DEBUG: AuthProvider iniciando loginPaciente para $email');
      final response = await ApiService.loginPaciente(email, password);

      // Intentar extraer el ID del cuerpo o del token
      String? userId;
      try {
        userId = response['id_paciente']?.toString() ??
            response['id']?.toString() ??
            response['user_id']?.toString();
      } catch (e) {
        debugPrint('DEBUG: Error extrayendo ID de respuesta: $e');
      }

      if ((userId == null || userId == 'null') &&
          response['access_token'] != null) {
        userId = _extractIdFromToken(response['access_token']);
      }

      _user = User(
        id: userId,
        email: email,
        userType: 'paciente',
        token: response['access_token'],
        nombre: response['nombre'] ?? email.split('@').first,
      );

      await _saveUserToStorage(_user!);

      // Iniciar la carga del perfil en segundo plano sin bloquear el login principal
      _cargarPerfil();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('DEBUG: AuthProvider error en loginPaciente: $e');
      _error = e.toString().contains('422')
          ? 'Error de validación (422). Verifique sus datos.'
          : e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Login Psicólogo
  Future<bool> loginPsicologo(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await ApiService.loginPsicologo(email, password);

      _user = User(
        email: email,
        userType: 'psicologo',
        token: response['access_token'],
      );

      await _saveUserToStorage(_user!);

      // Iniciar la carga del perfil en segundo plano
      _cargarPerfil();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Registro Paciente
  Future<bool> registrarPaciente({
    required String nombre,
    required String apellido,
    required String email,
    required String password,
    String? telefono,
    String? dniNif,
    String? fechaNacimiento,
    String? fotoPerfilBase64,
    String? fotoDniBase64,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      print('DEBUG: AuthProvider iniciando registrarPaciente para $email');
      final regResponse = await ApiService.registrarPaciente(
        nombre: nombre,
        apellido: apellido,
        email: email,
        password: password,
        telefono: telefono,
        dniNif: dniNif,
        fechaNacimiento: fechaNacimiento,
        fotoPerfilBase64: fotoPerfilBase64,
        fotoDniBase64: fotoDniBase64,
      );
      print('DEBUG: AuthProvider registro exitoso: $regResponse');

      // Después de registrar, hacer login automático
      print('DEBUG: AuthProvider iniciando login automático para $email');
      final loginResult = await loginPaciente(email, password);
      print('DEBUG: AuthProvider resultado login automático: $loginResult');

      _isLoading = false;
      notifyListeners();
      return loginResult;
    } catch (e) {
      print('DEBUG: AuthProvider error en registro: $e');
      _error = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Registro Psicólogo
  Future<bool> registrarPsicologo({
    required String nombre,
    required String apellido,
    required String email,
    required String password,
    required String numeroLicencia,
    required String institucion,
    required List<int> especialidades,
    String? telefono,
    String? documentoBase64,
    String? fotoPerfilBase64,
    double? precioOnline,
    String? numeroCuenta,
    String? banco,
    String? titularCuenta,
    String? bio,
    int? aniosExperiencia,
    int? verificado,
    bool? biometricoVerificado,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await ApiService.registrarPsicologo(
        nombre: nombre,
        apellido: apellido,
        email: email,
        password: password,
        numeroLicencia: numeroLicencia,
        institucion: institucion,
        especialidades: especialidades,
        telefono: telefono,
        documentoBase64: documentoBase64,
        fotoPerfilBase64: fotoPerfilBase64,
        precioOnline: precioOnline,
        numeroCuenta: numeroCuenta,
        banco: banco,
        titularCuenta: titularCuenta,
        bio: bio,
        aniosExperiencia: aniosExperiencia,
        verificado: verificado,
        biometricoVerificado: biometricoVerificado,
      );

      // Después de registrar, hacer login automático
      final loginResult = await loginPsicologo(email, password);

      _isLoading = false;
      notifyListeners();
      return loginResult;
    } catch (e) {
      _error = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Sincronizar Token FCM con el backend
  Future<void> syncFcmToken() async {
    if (_user?.token == null) return;

    try {
      final fcmToken = await NotificationService.getToken();
      if (fcmToken != null) {
        await ApiService.actualizarFcmToken(
          token: _user!.token!,
          fcmToken: fcmToken,
        );
        debugPrint('Token FCM sincronizado con éxito');
      }

      // Register refresh callback so rotated tokens are auto-synced
      NotificationService.setTokenRefreshCallback((newToken) async {
        if (_user?.token == null) return;
        try {
          await ApiService.actualizarFcmToken(
            token: _user!.token!,
            fcmToken: newToken,
          );
          debugPrint('Token FCM renovado y sincronizado con éxito');
        } catch (e) {
          debugPrint('Error sincronizando token FCM renovado: $e');
        }
      });
    } catch (e) {
      debugPrint('Error sincronizando Token FCM: $e');
    }
  }

  // Cargar perfil del usuario
  Future<void> _cargarPerfil() async {
    if (_user?.token == null) return;

    try {
      if (_user!.userType == 'paciente') {
        _perfil = await ApiService.obtenerPerfilPaciente(_user!.token!);
      } else if (_user!.userType == 'psicologo') {
        _perfil = await ApiService.obtenerPerfilPsicologo(_user!.token!);
      }

      if (_perfil != null) {
        _user = User(
          id: _user!.userType == 'paciente'
              ? _perfil!['id_paciente']?.toString()
              : _perfil!['id_psicologo']?.toString(),
          email: _perfil!['email'] ?? _user!.email,
          userType: _user!.userType,
          token: _user!.token,
          nombre: _perfil!['nombre'],
        );
        await _saveUserToStorage(_user!);
        notifyListeners();
        // Sincronizar token después de cargar perfil
        syncFcmToken();
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  // Obtener perfil actualizado
  Future<Map<String, dynamic>?> obtenerPerfil() async {
    if (_user?.token == null) return null;

    try {
      if (_user!.userType == 'paciente') {
        _perfil = await ApiService.obtenerPerfilPaciente(_user!.token!);
      } else if (_user!.userType == 'psicologo') {
        _perfil = await ApiService.obtenerPerfilPsicologo(_user!.token!);
      }
      notifyListeners();
      return _perfil;
    } catch (e) {
      debugPrint('Error getting profile: $e');
    }
    return null;
  }

  // Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _user = null;
    _perfil = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
