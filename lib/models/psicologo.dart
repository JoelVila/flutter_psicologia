import 'package:psicologia_app/config/app_config.dart';

class Psicologo {
  final String? id;
  final String nombreCompleto;
  final String email;
  final String numeroLicencia;
  final String institucion;
  List<String> especialidades; // Mutable para permitir conversión ID->nombre
  final String? especialidadId; // ID de la especialidad del psicólogo
  final String? documentoAcreditacion;
  final bool? verificado;
  final double? precioVideollamada;
  final int? aniosExperiencia;
  final String? bio;
  final List<String>? horariosDisponibles;
  final String? fotoPerfil;
  final String? telefono;
  final String? videoPresentacionUrl;
  final String? linkedinUrl;
  final bool? ofreceSesionIntro;
  final double? precioSesionIntro;

  Psicologo({
    this.id,
    required this.nombreCompleto,
    required this.email,
    required this.numeroLicencia,
    required this.institucion,
    required this.especialidades,
    this.especialidadId,
    this.documentoAcreditacion,
    this.verificado,
    this.precioVideollamada,
    this.aniosExperiencia,
    this.bio,
    this.horariosDisponibles,
    this.fotoPerfil,
    this.telefono,
    this.videoPresentacionUrl,
    this.linkedinUrl,
    this.ofreceSesionIntro,
    this.precioSesionIntro,
    this.valoracionMedia,
    this.totalResenas,
  });

  final double? valoracionMedia;
  final int? totalResenas;

  factory Psicologo.fromJson(Map<String, dynamic> json) {
    // Parse horarios disponibles from string or list
    List<String>? horarios;
    if (json['horarios_disponibles'] != null) {
      if (json['horarios_disponibles'] is String) {
        horarios = (json['horarios_disponibles'] as String)
            .split(',')
            .map((e) => e.trim())
            .toList();
      } else if (json['horarios_disponibles'] is List) {
        horarios = (json['horarios_disponibles'] as List)
            .map((e) => e.toString())
            .toList();
      }
    }

    // Parse especialidades - puede venir como String, List, o especialidad_id
    List<String> especialidadesList = [];
    String? especialidadIdValue;

    // Capturar el ID de la especialidad
    if (json['especialidad_id'] != null) {
      // Si es un entero o string, tomarlo directamente
      if (json['especialidad_id'] is int) {
        especialidadIdValue = json['especialidad_id'].toString();
      } else if (json['especialidad_id'] is String) {
        especialidadIdValue = json['especialidad_id'];
      }
    }

    // Primero intentar con especialidad_nombres (si el backend lo envía)
    if (json['especialidad_nombres'] != null) {
      if (json['especialidad_nombres'] is String) {
        especialidadesList = (json['especialidad_nombres'] as String)
            .split(RegExp(r'[,\s]+')) // Separar por comas o espacios
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      } else if (json['especialidad_nombres'] is List) {
        especialidadesList = (json['especialidad_nombres'] as List)
            .map((e) => e.toString())
            .toList();
      }
    }

    // Si no hay especialidad_nombres, intentar con especialidad_id (IDs)
    if (especialidadesList.isEmpty && json['especialidad_id'] != null) {
      if (json['especialidad_id'] is String) {
        especialidadesList = (json['especialidad_id'] as String)
            .split(RegExp(r'[,\s]+')) // Separar por comas o espacios
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      } else if (json['especialidad_id'] is List) {
        especialidadesList =
            (json['especialidad_id'] as List).map((e) => e.toString()).toList();
      }
    }

    // Si no hay especialidad_id, usar especialidades
    if (especialidadesList.isEmpty && json['especialidades'] != null) {
      if (json['especialidades'] is String) {
        especialidadesList = (json['especialidades'] as String)
            .split(RegExp(r'[,\s]+')) // Separar por comas o espacios
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      } else if (json['especialidades'] is List) {
        especialidadesList =
            (json['especialidades'] as List).map((e) => e.toString()).toList();
      }
    }

    print(
        'Psicologo ${json['nombre'] ?? json['nombre_completo']}: raw_especialidad_id=${json['especialidad_id']}, parsed=$especialidadesList, especialidadId=$especialidadIdValue, foto_perfil=${json['foto_perfil'] != null ? 'SI (${(json['foto_perfil'] as String).length} chars)' : 'NO'}');

    // Nombre puede venir como 'nombre', 'nombre_completo' o 'nombreCompleto'
    String nombre = json['nombre_completo'] ??
        json['nombreCompleto'] ??
        json['nombre'] ??
        '';

    final String? foto = json['foto_perfil'] ?? json['fotoPerfil'];
    String? fotoUrl;
    if (foto != null && foto.startsWith('/')) {
      fotoUrl = '${AppConfig.baseUrl}$foto';
    } else {
      fotoUrl = foto;
    }

    return Psicologo(
      id: (json['id_psicologo'] ?? json['id'])?.toString(),
      nombreCompleto: nombre,
      email: json['email'] ?? '',
      numeroLicencia: json['numero_licencia'] ?? json['numeroLicencia'] ?? '',
      institucion: json['institucion'] ?? '',
      especialidades: especialidadesList,
      especialidadId: especialidadIdValue,
      documentoAcreditacion:
          json['documento_acreditacion'] ?? json['documentoAcreditacion'],
      verificado: json['verificado'],
      precioVideollamada: (json['precio_online'] ??
              json['precio_videollamada'] ??
              json['precioVideollamada'])
          ?.toDouble(),
      aniosExperiencia:
          json['anios_experiencia'] ?? json['aniosExperiencia'] ?? 0,
      bio: json['bio'] ?? '',
      horariosDisponibles: horarios,
      fotoPerfil: fotoUrl,
      telefono: json['telefono']?.toString(),
      videoPresentacionUrl: json['video_presentacion_url'],
      linkedinUrl: json['linkedin_url'],
      ofreceSesionIntro: json['ofrece_sesion_intro'] == true || json['ofrece_sesion_intro'] == 1,
      precioSesionIntro: (json['precio_sesion_intro'] ?? 0.0).toDouble(),
      valoracionMedia: (json['valoracion_media'] ?? (json['valoracion']?['puntuacion_media'] ?? 0.0)).toDouble(),
      totalResenas: json['total_resenas'] ?? (json['valoracion']?['total_resenas'] ?? 0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre_completo': nombreCompleto,
      'email': email,
      'numero_licencia': numeroLicencia,
      'institucion': institucion,
      'especialidades': especialidades.join(', '),
      'especialidad_id': especialidadId,
      'documento_acreditacion': documentoAcreditacion,
      'verificado': verificado,
      'precio_videollamada': precioVideollamada,
      'anios_experiencia': aniosExperiencia,
      'bio': bio,
      'horarios_disponibles': horariosDisponibles?.join(', '),
      'foto_perfil': fotoPerfil,
      'telefono': telefono,
      'video_presentacion_url': videoPresentacionUrl,
      'linkedin_url': linkedinUrl,
      'ofrece_sesion_intro': ofreceSesionIntro,
      'precio_sesion_intro': precioSesionIntro,
      'valoracion_media': valoracionMedia,
      'total_resenas': totalResenas,
    };
  }
}
