import 'package:psicologia_app/config/app_config.dart';

class Cita {
  final String id;
  final String pacienteId;
  final String psicologoId;
  final String psicologoNombre;
  final String? psicologoFoto;
  final String pacienteNombre;
  final String? pacienteFoto;
  final DateTime fecha;
  final String hora;
  final String tipo; // 'videollamada'
  final String estado; // 'programada', 'en_curso', 'completada', 'cancelada'
  final double precio;
  final String? enlaceMeet;
  final String motivo;
  final String? motivoConsulta;
  final String? motivoCancelacion;
  final String? documentacionCancelacion;
  final double? valoracionMedia;
  final int? totalResenas;

  Cita({
    required this.id,
    required this.pacienteId,
    required this.psicologoId,
    required this.psicologoNombre,
    this.psicologoFoto,
    required this.pacienteNombre,
    this.pacienteFoto,
    required this.fecha,
    required this.hora,
    required this.tipo,
    required this.estado,
    required this.precio,
    this.enlaceMeet,
    this.motivo = '',
    this.motivoConsulta,
    this.motivoCancelacion,
    this.documentacionCancelacion,
    this.valoracionMedia,
    this.totalResenas,
  });

  factory Cita.fromJson(Map<String, dynamic> json) {
    // Handle nested psychologist/paciente objects if they exist
    final psicologo = json['psicologo'];
    final paciente = json['paciente'];

    // Get Psychologist Name
    String getPsicoNombre() {
      if (psicologo is Map) return '${psicologo['nombre'] ?? ''} ${psicologo['apellido'] ?? ''}'.trim();
      return (json['psicologo_nombre'] ?? json['psicologo'] ?? '').toString();
    }

    // Get Patient Name
    String getPacNombre() {
      if (paciente is Map) return '${paciente['nombre'] ?? ''} ${paciente['apellido'] ?? ''}'.trim();
      return (json['paciente_nombre'] ?? json['paciente'] ?? '').toString();
    }

    String? pFoto = (psicologo is Map
        ? psicologo['foto_perfil']
        : json['psicologo_foto']);
    if (pFoto != null && pFoto.startsWith('/')) pFoto = '${AppConfig.baseUrl}$pFoto';

    String? pacFoto =
        (paciente is Map ? paciente['foto_perfil'] : json['paciente_foto']);
    if (pacFoto != null && pacFoto.startsWith('/')) pacFoto = '${AppConfig.baseUrl}$pacFoto';

    String? docCancel = json['documentacion_cancelacion'];
    if (docCancel != null && docCancel.startsWith('/')) docCancel = '${AppConfig.baseUrl}$docCancel';

    return Cita(
      id: (json['id_cita'] ?? json['id'])?.toString() ?? '',
      pacienteId: (paciente is Map ? paciente['id'] : json['id_paciente'])
              ?.toString() ??
          '',
      psicologoId: (psicologo is Map ? psicologo['id'] : json['id_psicologo'])
              ?.toString() ??
          '',
      psicologoNombre: getPsicoNombre(),
      psicologoFoto: pFoto,
      pacienteNombre: getPacNombre(),
      pacienteFoto: pacFoto,
      fecha: DateTime.parse(json['fecha'] ?? DateTime.now().toIso8601String()),
      hora: json['hora'] ?? '',
      tipo: json['tipo_cita'] ?? json['tipo'] ?? 'videollamada',
      estado: json['estado'] ?? 'programada',
      precio: (json['precio'] ?? json['precio_cita'] ?? 0).toDouble(),
      enlaceMeet: json['enlace_meet'],
      motivo: json['motivo'] ?? '',
      motivoConsulta: json['motivo_orientativo'],
      motivoCancelacion: json['motivo_cancelacion'],
      documentacionCancelacion: docCancel,
      valoracionMedia:
          (psicologo is Map ? psicologo['valoracion_media'] : null)?.toDouble(),
      totalResenas: (psicologo is Map ? psicologo['total_resenas'] : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'paciente_id': pacienteId,
      'psicologo_id': psicologoId,
      'psicologo_nombre': psicologoNombre,
      'psicologo_foto': psicologoFoto,
      'paciente_nombre': pacienteNombre,
      'paciente_foto': pacienteFoto,
      'fecha': fecha.toIso8601String(),
      'hora': hora,
      'tipo': tipo,
      'estado': estado,
      'precio': precio,
      'enlace_meet': enlaceMeet,
      'motivo': motivo,
      'motivo_orientativo': motivoConsulta,
      'motivo_cancelacion': motivoCancelacion,
      'documentacion_cancelacion': documentacionCancelacion,
    };
  }
}
