import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:psicologia_app/models/psicologo.dart';
import 'package:psicologia_app/models/cita.dart';
import 'package:psicologia_app/models/informe.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:psicologia_app/config/app_config.dart';

class ApiService {
  // URL dinámica según entorno (dev vs producción) desde AppConfig
  static String get baseUrl => AppConfig.baseUrl;
  static String get authUrl => '${AppConfig.baseUrl}/auth';
  static String get mainUrl => '${AppConfig.baseUrl}/main';

  // Headers comunes
  static Map<String, String> _getHeaders({String? token}) {
    final headers = {
      'Content-Type': 'application/json',
    };
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // Manejo centralizado de errores de red
  static Exception _handleNetworkError(dynamic e) {
    if (e is TimeoutException) {
      return Exception(
          'El servidor está tardando demasiado en responder. Por favor, comprueba tu conexión e inténtalo de nuevo.');
    } else if (e is SocketException) {
      return Exception(
          'No se pudo conectar con el servidor. Por favor, comprueba tu conexión a internet.');
    } else {
      return Exception('Error de conexión: $e');
    }
  }

  // ==================== AUTH - PACIENTE ====================

  // LOGIN - Paciente
  static Future<Map<String, dynamic>> loginPaciente(
      String email, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('$mainUrl/login_paciente'),
            headers: _getHeaders(),
            body: jsonEncode({
              'email': email,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        // Si el backend devuelve id_paciente en el login, lo incluimos
        return data;
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['error'] ?? body['msg'] ?? 'Error al iniciar sesión');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // REGISTRO - Paciente
  static Future<Map<String, dynamic>> registrarPaciente({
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
    try {
      final payload = {
        'nombre': nombre,
        'apellido': apellido,
        'email': email,
        'password': password,
        if (telefono != null && telefono.isNotEmpty) 'telefono': telefono,
        if (dniNif != null && dniNif.isNotEmpty) 'dni_nif': dniNif,
        if (fechaNacimiento != null && fechaNacimiento.isNotEmpty)
          'fecha_nacimiento': fechaNacimiento,
        if (fotoPerfilBase64 != null) 'foto_perfil': fotoPerfilBase64,
        if (fotoDniBase64 != null) 'foto_dni': fotoDniBase64,
      };

      // print('DEBUG: RegistrarPaciente payload: ${jsonEncode(payload)}');

      final response = await http.post(
        Uri.parse('$mainUrl/register_paciente'),
        headers: _getHeaders(),
        body: jsonEncode(payload),
      );

      print('DEBUG: RegistrarPaciente status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          return jsonDecode(response.body);
        } catch (e) {
          print('DEBUG: Fallo al parsear JSON exitoso: ${response.body}');
          throw Exception('Respuesta del servidor no es JSON válido');
        }
      } else {
        try {
          final Map<String, dynamic> body = jsonDecode(response.body);
          String errorMsg = body['msg'] ?? body['error'] ?? 'Error desconocido';
          if (body.containsKey('errors')) {
            errorMsg += ': ${body['errors']}';
          }
          throw Exception(errorMsg);
        } catch (e) {
          print('DEBUG: Fallo al parsear JSON de error: ${response.body}');
          throw Exception(
              'Error del servidor (${response.statusCode}): ${response.body.length > 100 ? response.body.substring(0, 100) : response.body}');
        }
      }
    } catch (e) {
      print('DEBUG: RegistrarPaciente error: $e');
      if (e is Exception) rethrow;
      throw Exception('Error de conexión: $e');
    }
  }

  // PERFIL - Paciente
  static Future<Map<String, dynamic>> obtenerPerfilPaciente(
      String token) async {
    int retries = 0;
    while (retries < 2) {
      try {
        final response = await http
            .get(
              Uri.parse('$mainUrl/perfil_paciente'),
              headers: _getHeaders(token: token),
            )
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          return jsonDecode(response.body);
        } else {
          throw Exception('Error al obtener perfil (${response.statusCode})');
        }
      } catch (e) {
        retries++;
        if (retries >= 2) {
          throw _handleNetworkError(e);
        }
        await Future.delayed(const Duration(seconds: 1));
      }
    }
    throw Exception('Error inesperado en obtenerPerfilPaciente');
  }

  // ACTUALIZAR PERFIL - Paciente
  static Future<Map<String, dynamic>> actualizarPerfilPaciente({
    required String token,
    String? nombre,
    String? apellido,
    String? email,
    String? telefono,
    String? fechaNacimiento,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (nombre != null) body['nombre'] = nombre;
      if (apellido != null) body['apellido'] = apellido;
      // Email is not editable, so we don't send it
      if (telefono != null) body['telefono'] = telefono;
      if (fechaNacimiento != null) body['fecha_nacimiento'] = fechaNacimiento;

      final response = await http.put(
        Uri.parse('$mainUrl/pacientes/perfil'),
        headers: _getHeaders(token: token),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final responseBody = jsonDecode(response.body);
        throw Exception(responseBody['msg'] ?? 'Error al actualizar perfil');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ACTUALIZAR FCM TOKEN
  static Future<void> actualizarFcmToken({
    required String token,
    required String fcmToken,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/usuario/fcm-token'),
        headers: _getHeaders(token: token),
        body: jsonEncode({'fcm_token': fcmToken}),
      );

      if (response.statusCode != 200) {
        final data = jsonDecode(response.body);
        print('Error en servidor al actualizar FCM: ${data['msg']}');
      }
    } catch (e) {
      print('Error de red al enviar Token FCM: $e');
    }
  }

  // ==================== AUTH - PSICOLOGO ====================

  // LOGIN - Psicólogo (necesitarás añadir este endpoint en tu backend)
  static Future<Map<String, dynamic>> loginPsicologo(
      String email, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('$authUrl/login'),
            headers: _getHeaders(),
            body: jsonEncode({
              'email': email,
              'password': password,
              'role': 'psicologo',
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['error'] ?? body['msg'] ?? 'Error al iniciar sesión');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // PERFIL - Psicólogo
  static Future<Map<String, dynamic>> obtenerPerfilPsicologo(
      String token) async {
    int retries = 0;
    while (retries < 2) {
      try {
        final response = await http
            .get(
              Uri.parse('$mainUrl/psicologos/perfil'),
              headers: _getHeaders(token: token),
            )
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          return jsonDecode(response.body);
        } else {
          throw Exception('Error al obtener perfil (${response.statusCode})');
        }
      } catch (e) {
        retries++;
        if (retries >= 2) {
          throw _handleNetworkError(e);
        }
        await Future.delayed(const Duration(seconds: 1));
      }
    }
    throw Exception('Error inesperado en obtenerPerfilPsicologo');
  }

  // ACTUALIZAR PERFIL - Psicólogo
  static Future<Map<String, dynamic>> actualizarPerfilPsicologo({
    required String token,
    String? nombre,
    String? apellido,
    String? telefono,
    String? bio,
    int? aniosExperiencia,
    double? precioOnline,
    String? videoPresentacionUrl,
    String? linkedinUrl,
    bool? ofreceSesionIntro,
    double? precioSesionIntro,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (nombre != null) body['nombre'] = nombre;
      if (apellido != null) body['apellido'] = apellido;
      if (telefono != null) body['telefono'] = telefono;
      if (bio != null) body['bio'] = bio;
      if (aniosExperiencia != null) body['anios_experiencia'] = aniosExperiencia;
      if (precioOnline != null) body['precio_online'] = precioOnline;
      if (videoPresentacionUrl != null) {
        body['video_presentacion_url'] = videoPresentacionUrl;
      }
      // Permite enviar string vacío para borrar el enlace
      if (linkedinUrl != null) {
        body['linkedin_url'] = linkedinUrl.trim().isEmpty ? null : linkedinUrl.trim();
      }
      if (ofreceSesionIntro != null) {
        body['ofrece_sesion_intro'] = ofreceSesionIntro;
      }
      if (precioSesionIntro != null) {
        body['precio_sesion_intro'] = precioSesionIntro;
      }

      final response = await http.put(
        Uri.parse('$mainUrl/psicologos/perfil'),
        headers: _getHeaders(token: token),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final responseBody = jsonDecode(response.body);
        throw Exception(responseBody['msg'] ?? 'Error al actualizar perfil');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // OBTENER ESPECIALIDADES
  static Future<List<Map<String, dynamic>>> getEspecialidades() async {
    try {
      print(
          '🔍 Intentando cargar especialidades desde: $mainUrl/especialidades');

      final response = await http.get(
        Uri.parse('$mainUrl/especialidades'),
        headers: _getHeaders(),
      );

      print('📡 Respuesta del servidor - Status: ${response.statusCode}');
      print('📡 Respuesta del servidor - Body: ${response.body}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        print('✅ Especialidades cargadas: ${data.length} encontradas');
        return data.cast<Map<String, dynamic>>();
      } else {
        print(
            '❌ Error del servidor: ${response.statusCode} - ${response.body}');
        throw Exception(
            'Error al obtener especialidades: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error en getEspecialidades: $e');
      throw Exception('Error de conexión: $e');
    }
  }

  // Verify Stripe payment and create appointment
  static Future<Map<String, dynamic>> verificarPagoYCrearCita({
    required String token,
    required String sessionId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/pagos/verificar-y-crear'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'session_id': sessionId,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al verificar pago: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // Password Reset - Request reset token
  static Future<void> solicitarRestablecimientoPassword({
    required String email,
    required String userType,
  }) async {
    try {
      final endpoint = userType == 'paciente'
          ? '/forgot-password/paciente'
          : '/forgot-password/psicologo';

      final response = await http.post(
        Uri.parse('$mainUrl$endpoint'),
        headers: _getHeaders(),
        body: jsonEncode({
          'email': email,
        }),
      );

      if (response.statusCode == 200) {
        return;
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['msg'] ?? 'Error al solicitar restablecimiento');
      }
    } catch (e) {
      rethrow;
    }
  }

  // Password Reset - Reset with token
  static Future<void> restablecerPassword({
    required String token,
    required String newPassword,
    required String userType,
  }) async {
    try {
      final endpoint = userType == 'paciente'
          ? '/reset-password/paciente'
          : '/reset-password/psicologo';

      final response = await http.post(
        Uri.parse('$mainUrl$endpoint'),
        headers: _getHeaders(),
        body: jsonEncode({
          'token': token,
          'new_password': newPassword,
        }),
      );

      if (response.statusCode == 200) {
        return;
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['msg'] ?? 'Error al restablecer contraseña');
      }
    } catch (e) {
      rethrow;
    }
  }

  // REGISTRO - Psicólogo (necesitarás añadir este endpoint en tu backend)
  static Future<Map<String, dynamic>> registrarPsicologo({
    required String nombre,
    required String apellido,
    required String email,
    required String password,
    required String numeroLicencia,
    required String institucion,
    required List<int> especialidades, // Cambiado a List<int>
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
    String? linkedinUrl,
  }) async {
    try {
      final body = {
        'nombre': nombre,
        'apellido': apellido,
        'email': email,
        'password': password,
        'numero_licencia': numeroLicencia,
        'institucion': institucion,
        'especialidades': especialidades,
        'role': 'psicologo',
        if (telefono != null && telefono.isNotEmpty) 'telefono': telefono,
        'precio_online': precioOnline,
        'precio_llamada': 0.0,
        'precio_chat': 0.0,
        'precio_telefono': 0.0,
        'precio_urgencia': 0.0,
        'precio_presencial': 0.0,
        'numero_cuenta': numeroCuenta,
        'banco': banco,
        'titular_cuenta': titularCuenta,
        'bio': bio,
        'anios_experiencia': aniosExperiencia,
        'verificado': verificado ?? 0,
        'biometrico_verificado': biometricoVerificado ?? false,
        if (linkedinUrl != null && linkedinUrl.isNotEmpty) 'linkedin_url': linkedinUrl,
      };

      if (documentoBase64 != null) {
        body['documento_acreditacion'] = documentoBase64;
      }
      if (fotoPerfilBase64 != null) {
        body['foto_perfil'] = fotoPerfilBase64;
      }

      final response = await http.post(
        Uri.parse('$authUrl/register'),
        headers: _getHeaders(),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        final responseBody = jsonDecode(response.body);
        throw Exception(responseBody['msg'] ?? responseBody['error'] ?? 'Error al registrar');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ==================== SUBIR FOTOS DE PERFIL ====================

  // SUBIR FOTO PSICÓLOGO
  static Future<String> subirFotoPsicologo({
    required String token,
    required String filePath,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$mainUrl/psicologos/subir-foto'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('foto', filePath));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['url'] as String;
      } else {
        final data = jsonDecode(response.body);
        throw Exception(data['msg'] ?? 'Error al subir foto');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // SUBIR FOTO PACIENTE - Usa PUT /pacientes/perfil
  static Future<String> subirFotoPaciente({
    required String token,
    required String fotoBase64,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$mainUrl/pacientes/perfil'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'foto_perfil': fotoBase64,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['paciente']?['foto_perfil'] ?? fotoBase64;
      } else {
        final data = jsonDecode(response.body);
        throw Exception(data['msg'] ?? 'Error al subir foto');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ==================== PSICOLOGOS ====================

  // LISTAR PSICÓLOGOS (para pacientes buscando psicólogos)
  static Future<List<Psicologo>> listarPsicologos(
      {required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/psicologos'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Psicologo.fromJson(json)).toList();
      } else {
        throw Exception('Error al cargar psicólogos');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // BUSCAR PSICÓLOGOS (con filtros)
  static Future<List<Psicologo>> buscarPsicologos({
    required String token,
    String? query,
    String? especialidad,
    double? precioMin,
    double? precioMax,
    double? ratingMin,
  }) async {
    try {
      // Construir parámetros de query
      final queryParams = <String, String>{};
      if (query != null && query.isNotEmpty) queryParams['q'] = query;
      if (especialidad != null && especialidad != 'Todos') {
        queryParams['especialidad'] = especialidad;
      }
      if (precioMin != null) queryParams['precio_min'] = precioMin.toString();
      if (precioMax != null) queryParams['precio_max'] = precioMax.toString();
      if (ratingMin != null) queryParams['rating_min'] = ratingMin.toString();

      final uri = Uri.parse('$mainUrl/psicologos/search').replace(
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final response = await http.get(
        uri,
        headers: _getHeaders(token: token),
      );

      print('buscarPsicologos response status: ${response.statusCode}');
      print('buscarPsicologos response body: ${response.body}');

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(response.body);

        // El backend puede devolver una lista directa o un objeto con una clave
        List<dynamic> data;
        if (decoded is List) {
          data = decoded;
        } else if (decoded is Map && decoded['psicologos'] != null) {
          data = decoded['psicologos'] as List;
        } else if (decoded is Map && decoded['data'] != null) {
          data = decoded['data'] as List;
        } else {
          print('Formato inesperado de respuesta: $decoded');
          data = [];
        }

        print('Psicólogos encontrados: ${data.length}');
        return data.map((json) => Psicologo.fromJson(json)).toList();
      } else {
        throw Exception('Error al buscar psicólogos');
      }
    } catch (e) {
      print('Error en buscarPsicologos: $e');
      throw Exception('Error de conexión: $e');
    }
  }

  // OBTENER DETALLE DE UN PSICÓLOGO
  static Future<Psicologo> obtenerDetallePsicologo({
    required int idPsicologo,
    String? token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/psicologos/$idPsicologo'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(response.body);
        return Psicologo.fromJson(decoded);
      } else {
        throw Exception('Error al obtener detalle del psicólogo');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // VER DISPONIBILIDAD DE UN PSICÓLOGO
  static Future<List<Map<String, dynamic>>> obtenerDisponibilidadPsicologo({
    required int idPsicologo,
    required String fecha,
    String? token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
            '$mainUrl/psicologos/$idPsicologo/disponibilidad?fecha=$fecha'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final dynamic decoded = jsonDecode(response.body);

        // Si es un Map, extraemos la lista de horarios
        if (decoded is Map<String, dynamic> &&
            decoded.containsKey('horarios_disponibles')) {
          final List<dynamic> horariosRaw = decoded['horarios_disponibles'];
          // Convertimos ["09:00", ...] a [{"hora": "09:00", "disponible": true}, ...] para ser compatible con el resto de la App
          return horariosRaw
              .map((h) => {'hora': h.toString(), 'disponible': true})
              .toList();
        }

        // Si ya es una lista, la devolvemos tal cual
        if (decoded is List) {
          return decoded.cast<Map<String, dynamic>>();
        }

        return [];
      } else if (response.statusCode == 404) {
        // Endpoint not found - return empty to use fallback
        return [];
      } else {
        throw Exception('Error al obtener disponibilidad');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ==================== VERIFICACIÓN Y BIOMETRÍA ====================

  // ANALIZAR DOCUMENTO (OCR) - Para psicólogos
  static Future<Map<String, dynamic>> analizarDocumento({
    required String token,
    required String filePath,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$mainUrl/analyze-document'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('file', filePath));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final data = jsonDecode(response.body);
        throw Exception(data['msg'] ?? 'Error al analizar documento');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // VERIFICACIÓN BIOMÉTRICA (DNI vs Selfie)
  static Future<Map<String, dynamic>> verificarIdentidadBiometrica({
    String? token,
    required String dniImagePath,
    required String selfieImagePath,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$mainUrl/biometric/verify-identity'),
      );
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.files
          .add(await http.MultipartFile.fromPath('dni_image', dniImagePath));
      request.files.add(
          await http.MultipartFile.fromPath('selfie_image', selfieImagePath));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final data = jsonDecode(response.body);
        throw Exception(data['msg'] ?? 'Error en verificación biométrica');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ==================== STRIPE CONNECT ====================

  static Future<String> getStripeOnboardingUrl({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/stripe/connect/url'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['url'] as String;
      } else {
        final data = jsonDecode(response.body);
        throw Exception(data['msg'] ?? 'Error al obtener URL de Stripe');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<bool> getStripeOnboardingStatus({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/stripe/connect/status'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['completed'] == true;
      } else {
        return false;
      }
    } catch (e) {
      print('Error checking Stripe status: $e');
      return false;
    }
  }

  // ==================== CITAS ====================

  // OBTENER MIS INFORMES (Como Paciente)
  static Future<List<Informe>> obtenerMisInformes({
    required String token,
    required String idPaciente,
  }) async {
    try {
      // El endpoint correcto es /pacientes/informes (autenticado por JWT)
      final response = await http.get(
        Uri.parse('$mainUrl/pacientes/informes'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Informe.fromJson(json)).toList();
      } else {
        throw Exception('Error al obtener informes: ${response.body}');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // OBTENER MIS CITAS (Como Paciente)
  static Future<List<Cita>> obtenerMisCitas({
    required String token,
    String? estado, // 'proximas', 'pasadas', 'canceladas'
  }) async {
    try {
      String url = '$mainUrl/pacientes/citas';
      if (estado != null) {
        url += '?estado=$estado';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Cita.fromJson(json)).toList();
      } else {
        throw Exception('Error al obtener citas: ${response.body}');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // OBTENER CITAS DEL PSICÓLOGO
  static Future<List<Cita>> obtenerCitasPsicologo({
    required String token,
    String? estado, // 'proximas', 'pasadas', 'todas'
  }) async {
    try {
      String url = '$mainUrl/psicologos/citas';
      if (estado != null) {
        url += '?estado=$estado';
      }

      final response = await http.get(
        Uri.parse(url),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Cita.fromJson(json)).toList();
      } else {
        throw Exception(
            'Error al obtener citas del psicólogo: ${response.body}');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // CREAR CHECKOUT DE PAGO (Stripe)
  static Future<Map<String, dynamic>> crearCheckoutPago({
    required String token,
    required String fecha,
    required String hora,
    required int idPsicologo,
    required String tipoCita,
    required double precioCita,
    String? idEspecialidad,
    String? motivoConsulta,
  }) async {
    try {
      final body = {
        'fecha': fecha,
        'hora': hora,
        'id_psicologo': idPsicologo,
        'tipo_cita': tipoCita,
        'precio_cita': precioCita,
        'is_urgente': false,
        'motivo_orientativo': motivoConsulta ?? '',
      };

      if (idEspecialidad != null) {
        body['id_especialidad'] = idEspecialidad;
      }

      print('📤 Creando checkout de pago: $body');

      final response = await http.post(
        Uri.parse('$mainUrl/pagos/crear-checkout'),
        headers: _getHeaders(token: token),
        body: jsonEncode(body),
      );

      print('📥 Respuesta checkout: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['msg'] ?? 'Error al crear checkout de pago');
      }
    } on Exception {
      rethrow;
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // REINTENTAR PAGO DE CITA EXISTENTE
  static Future<Map<String, dynamic>> reintentarPagoCita({
    required String token,
    required String idCita,
  }) async {
    try {
      print('📤 Reintentando pago para cita ID: $idCita');

      final response = await http.post(
        Uri.parse('$mainUrl/pagos/reintentar-pago/$idCita'),
        headers: _getHeaders(token: token),
      );

      print(
          '📥 Respuesta reintento pago: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['msg'] ?? 'Error al reintentar el pago');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // CREAR CITA
  static Future<Map<String, dynamic>> crearCita({
    required String token,
    required String fecha,
    required String hora,
    required int idPsicologo,
    required int idPaciente,
    String? tipoCita,
    double? precioCita,
    String? idEspecialidad,
  }) async {
    try {
      // Usamos agendarCita porque el endpoint /main/citas del backend es inestable
      return await agendarCita(
        token: token,
        fecha: fecha,
        hora: hora,
        idPsicologo: idPsicologo,
        tipoCita: tipoCita ?? 'videollamada',
        precioCita: precioCita,
        metodoPago: 'Tarjeta',
        idEspecialidad: idEspecialidad,
      );
    } catch (e) {
      throw Exception('Error al crear cita: $e');
    }
  }

  // AGENDAR CITA (Confirmar y Pagar)
  static Future<Map<String, dynamic>> agendarCita({
    required String token,
    required String fecha,
    required String hora,
    required int idPsicologo,
    required String tipoCita,
    double? precioCita,
    String? metodoPago,
    String? notas,
    String? idEspecialidad,
    String? motivoConsulta,
  }) async {
    try {
      final body = {
        'id_psicologo': idPsicologo,
        'fecha': fecha,
        'hora': hora,
        'tipo_cita': tipoCita,
        'motivo': notas ?? '', // Siempre enviar motivo, aunque sea vacío
        'es_urgente': false,
        'motivo_orientativo': motivoConsulta ?? '',
        'es_primera_vez': false, // Campo requerido por la BD
      };

      if (precioCita != null) body['precio_cita'] = precioCita;
      if (metodoPago != null) body['metodo_pago'] = metodoPago;
      if (idEspecialidad != null) {
        body['id_especialidad'] = int.parse(idEspecialidad);
      }

      print('📤 Enviando datos de cita: $body');

      final response = await http.post(
        Uri.parse('$mainUrl/citas/agendar'),
        headers: _getHeaders(token: token),
        body: jsonEncode(body),
      );

      print('📡 Respuesta agendar cita - Status: ${response.statusCode}');
      print('📡 Respuesta agendar cita - Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['msg'] ?? 'Error al agendar cita');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // LISTAR CITAS (General / Admin) - Intentará usar el rol del token si es posible
  static Future<List<Cita>> listarCitas({
    required String token,
    String? estado, // 'proximas', 'historial', 'todas'
  }) async {
    try {
      // Intentamos detectar el rol para usar el endpoint más rico en datos
      // Si falla, caemos en el genérico /citas
      try {
        // En una app real, el rol vendría del AuthProvider, aquí lo intentamos inferir
        // o simplemente probamos el de psicólogo primero ya que es el que más datos necesita
        return await obtenerCitasPsicologo(token: token, estado: estado);
      } catch (_) {
        String url = '$mainUrl/citas';
        if (estado != null) {
          url += '?estado=$estado';
        }

        final response = await http.get(
          Uri.parse(url),
          headers: _getHeaders(token: token),
        );

        if (response.statusCode == 200) {
          final List<dynamic> data = jsonDecode(response.body);
          return data.map((json) => Cita.fromJson(json)).toList();
        } else {
          throw Exception('Error al cargar citas');
        }
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ACTUALIZAR CITA (ej. Cancelar, cambiar enlace meet, etc)
  static Future<Map<String, dynamic>> actualizarCita({
    required String token,
    required String idCita,
    String? estado, // 'cancelada', 'confirmada', etc
    String? enlaceMeet,
    String? notas,
    String? motivoCancelacion,
    String? documentacionCancelacion,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (estado != null) body['estado'] = estado;
      if (enlaceMeet != null) body['enlace_meet'] = enlaceMeet;
      if (notas != null) body['motivo'] = notas; // Backend usa motivo
      if (motivoCancelacion != null) body['motivo_cancelacion'] = motivoCancelacion;
      if (documentacionCancelacion != null) body['documentacion_cancelacion'] = documentacionCancelacion;

      final response = await http.put(
        Uri.parse('$mainUrl/citas/$idCita'),
        headers: _getHeaders(token: token),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['msg'] ?? 'Error al actualizar la cita');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ==================== HISTORIAL CLINICO ====================

  // OBTENER HISTORIAL
  static Future<Map<String, dynamic>> obtenerHistorial({
    required String token,
    required int pacienteId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/historial/$pacienteId'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 404) {
        return {'contenido': '', 'fecha_creacion': null};
      } else {
        throw Exception('Error al obtener historial');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ACTUALIZAR HISTORIAL
  static Future<Map<String, dynamic>> actualizarHistorial({
    required String token,
    required int idPaciente,
    required String contenido,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/historial'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'id_paciente': idPaciente,
          'contenido': contenido,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al actualizar historial');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ==================== INFORMES ====================

  // CREAR INFORME
  static Future<Map<String, dynamic>> crearInforme({
    required String token,
    required int idPaciente,
    required int idPsicologo,
    required String contenido,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/psicologos/informes'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'id_paciente': idPaciente,
          'id_psicologo': idPsicologo,
          'texto_informe': contenido, // Backend expects texto_informe
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al crear informe');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // OBTENER INFORMES DEL PACIENTE
  static Future<List<Map<String, dynamic>>> obtenerInformesPaciente({
    required String token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/pacientes/informes'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Error al obtener informes');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // OBTENER INFORMES DEL PSICÓLOGO
  static Future<List<Map<String, dynamic>>> obtenerInformesPsicologo({
    required String token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/psicologos/informes'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        print('📥 Informes recibidos: ${response.body}');
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Error al obtener informes');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // CREAR INFORME DE SESIÓN (Psicólogo)
  static Future<Map<String, dynamic>> crearInformeSesion({
    required String token,
    required int idCita,
    required int idPaciente,
    required String notasSesion,
    String? tituloInforme,
    String? diagnostico,
    int? evaluacionProgreso,
    String? observaciones,
    List<String>? tareas,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/informes'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'id_cita': idCita,
          'id_paciente': idPaciente,
          'texto_informe': notasSesion,
          if (tituloInforme != null) 'titulo_informe': tituloInforme,
          if (diagnostico != null) 'diagnostico': diagnostico,
          if (evaluacionProgreso != null)
            'evaluacion_progreso': evaluacionProgreso,
          if (observaciones != null) 'observaciones': observaciones,
          if (tareas != null) 'tareas': tareas,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['msg'] ?? 'Error al crear informe de sesión');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<bool> toggleTareaCompletada({
    required String token,
    required int idTarea,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/informes/tareas/$idTarea/toggle'),
        headers: _getHeaders(token: token),
      );
      if (response.statusCode == 200) {
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // OBTENER DETALLE DE UN INFORME
  static Future<Map<String, dynamic>> obtenerInformeDetalle({
    required String token,
    required int idInforme,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/informes/$idInforme'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 404) {
        throw Exception('Informe no encontrado');
      } else {
        throw Exception('Error al obtener informe');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ==================== FACTURAS ====================

  // CREAR FACTURA
  static Future<Map<String, dynamic>> crearFactura({
    required String token,
    required int idPaciente,
    required int idPsicologo,
    String? numeroFactura,
    double? total,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/facturas'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'id_paciente': idPaciente,
          'id_psicologo': idPsicologo,
          'numero_factura': numeroFactura,
          'total': total,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al crear factura');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  // ==================== NOTIFICACIONES ====================

  // (Metodos eliminados para usar los nuevos unificados al final del archivo)


  // PDF REPORT
  static String getInformePdfUrl(int idInforme) {
    return '$baseUrl/informes/$idInforme/pdf';
  }

  static Future<void> descargarInformePdf(int idInforme) async {
    final url = Uri.parse(getInformePdfUrl(idInforme));
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('No se pudo abrir el enlace del PDF');
    }
  }

  // PDF FACTURA
  static String getFacturaPdfUrl(int idFactura) {
    return '$mainUrl/facturas/$idFactura/pdf';
  }

  static Future<void> descargarFacturaPdf(int idFactura) async {
    final url = Uri.parse(getFacturaPdfUrl(idFactura));
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('No se pudo abrir el enlace de la factura');
    }
  }

  // =====================================================
  // CONSENTIMIENTO INFORMADO
  // =====================================================

  /// Verifica si el paciente ya firmó el consentimiento con un psicólogo
  static Future<Map<String, dynamic>> checkConsentimiento({
    required String token,
    required int idPsicologo,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/consentimiento/check?id_psicologo=$idPsicologo'),
        headers: _getHeaders(token: token),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al verificar consentimiento');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  /// Registra la aceptación del consentimiento informado
  static Future<Map<String, dynamic>> aceptarConsentimiento({
    required String token,
    required int idPsicologo,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/consentimiento/aceptar'),
        headers: _getHeaders(token: token),
        body: jsonEncode({'id_psicologo': idPsicologo}),
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['msg'] ?? 'Error al registrar consentimiento');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  /// URL para descargar el PDF del consentimiento
  static String getConsentimientoPdfUrl(int idPsicologo) {
    return '$mainUrl/consentimiento/pdf?id_psicologo=$idPsicologo';
  }

  // =====================================================
  // ONBOARDING PSICÓLOGO
  // =====================================================

  /// Guarda el horario y máximo de pacientes del psicólogo
  static Future<Map<String, dynamic>> guardarOnboarding({
    required String token,
    required Map<String, dynamic> horario,
    required int maxPacientesDia,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/psicologos/onboarding'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'horario': horario,
          'max_pacientes_dia': maxPacientesDia,
        }),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['msg'] ?? 'Error al guardar configuración');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  /// Obtiene los slots disponibles de un psicólogo para una fecha
  static Future<Map<String, dynamic>> obtenerDisponibilidad({
    required int idPsicologo,
    required String fecha,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/psicologos/$idPsicologo/disponibilidad?fecha=$fecha'),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al obtener disponibilidad');
      }
    } catch (e) {
      throw Exception('Error: $e');
    }
  }

  // ==================== RESEÑAS / REVIEWS ====================

  static Future<Map<String, dynamic>> enviarResena({
    required String token,
    required int idPsicologo,
    required int puntuacion,
    String? comentario,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/resenas'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'id_psicologo': idPsicologo,
          'puntuacion': puntuacion,
          'comentario': comentario,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw body['msg'] ?? 'Error al enviar reseña';
      }
    } catch (e) {
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> obtenerResenasPsicologo({
    required int idPsicologo,
    String sortBy = 'newest',
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/psicologos/$idPsicologo/resenas?sort_by=$sortBy'),
        headers: _getHeaders(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al obtener reseñas');
      }
    } catch (e) {
      rethrow;
    }
  }

  // ==================== TICKETS / SOPORTE ====================

  static Future<List<dynamic>> listarTickets({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/tickets'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['error'] ?? 'Error al listar tickets');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<Map<String, dynamic>> crearTicket({
    required String token,
    required String asunto,
    required String descripcion,
    String prioridad = 'media',
    String? imagenAdjunta, // Base64
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/tickets'),
        headers: _getHeaders(token: token),
        body: jsonEncode({
          'asunto': asunto,
          'descripcion': descripcion,
          'prioridad': prioridad,
          'imagen_adjunta': imagenAdjunta,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['error'] ?? 'Error al crear ticket');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<Map<String, dynamic>> obtenerDetalleTicket({
    required String token,
    required int idTicket,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/tickets/$idTicket'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['error'] ?? 'Error al obtener detalle del ticket');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<List<dynamic>> obtenerMensajesTicket({
    required String token,
    required int idTicket,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/tickets/$idTicket/mensajes'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['error'] ?? 'Error al obtener mensajes del ticket');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<void> eliminarTicket({
    required String token,
    required int idTicket,
  }) async {
    try {
      final response = await http.delete(
        Uri.parse('$mainUrl/tickets/$idTicket'),
        headers: _getHeaders(token: token),
      );

      if (response.statusCode != 200) {
        final body = jsonDecode(response.body);
        throw Exception(body['error'] ?? 'Error al eliminar ticket');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<void> eliminarTicketsMasivo({
    required String token,
    required List<int> ids,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$mainUrl/tickets/bulk-delete'),
        headers: _getHeaders(token: token),
        body: jsonEncode({'ids': ids}),
      );

      if (response.statusCode != 200) {
        final body = jsonDecode(response.body);
        throw Exception(body['error'] ?? 'Error al eliminar tickets');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }
  // ==================== NOTIFICACIONES (INBOX) ====================

  static Future<List<dynamic>> listarNotificaciones({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/notificaciones'),
        headers: _getHeaders(token: token),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al cargar notificaciones');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }


  static Future<void> marcarTodasComoLeidas({required String token}) async {
    try {
      final response = await http.put(
        Uri.parse('$mainUrl/notificaciones/leer-todas'),
        headers: _getHeaders(token: token),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception('No se pudieron marcar todas como leídas');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<void> marcarNotificacionLeida({
    required String token,
    required int idNotificacion,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$mainUrl/notificaciones/$idNotificacion/leer'),
        headers: _getHeaders(token: token),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception('No se pudo marcar como leída');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<List<dynamic>> obtenerNotificaciones({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$mainUrl/notificaciones'),
        headers: _getHeaders(token: token),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Error al cargar notificaciones');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<void> eliminarNotificacion({
    required String token,
    required int idNotificacion,
  }) async {
    try {
      final response = await http.delete(
        Uri.parse('$mainUrl/notificaciones/$idNotificacion'),
        headers: _getHeaders(token: token),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception('No se pudo eliminar la notificación');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }

  static Future<void> eliminarMultiplesNotificaciones({
    required String token,
    required List<int> ids,
  }) async {
    try {
      final response = await http.delete(
        Uri.parse('$mainUrl/notificaciones/bulk-delete'),
        headers: _getHeaders(token: token),
        body: jsonEncode({'ids': ids}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception('No se pudieron eliminar las notificaciones');
      }
    } catch (e) {
      throw _handleNetworkError(e);
    }
  }
}

