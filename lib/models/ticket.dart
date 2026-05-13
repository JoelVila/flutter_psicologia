class Ticket {
  final int idTicket;
  final int? idPaciente;
  final int? idPsicologo;
  final String asunto;
  final String descripcion;
  final String estado;
  final String prioridad;
  final String? respuestaAdmin;
  final String? imagenAdjunta;
  final DateTime? fechaCreacion;
  final DateTime? fechaActualizacion;

  Ticket({
    required this.idTicket,
    this.idPaciente,
    this.idPsicologo,
    required this.asunto,
    required this.descripcion,
    required this.estado,
    required this.prioridad,
    this.respuestaAdmin,
    this.imagenAdjunta,
    this.fechaCreacion,
    this.fechaActualizacion,
  });

  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      idTicket: json['id_ticket'] as int,
      idPaciente: json['id_paciente'] as int?,
      idPsicologo: json['id_psicologo'] as int?,
      asunto: json['asunto'] as String? ?? '',
      descripcion: json['descripcion'] as String? ?? '',
      estado: json['estado'] as String? ?? 'abierto',
      prioridad: json['prioridad'] as String? ?? 'media',
      respuestaAdmin: json['respuesta_admin'] as String?,
      imagenAdjunta: json['imagen_adjunta'] as String?,
      fechaCreacion: json['fecha_creacion'] != null
          ? DateTime.tryParse(json['fecha_creacion'])
          : null,
      fechaActualizacion: json['fecha_actualizacion'] != null
          ? DateTime.tryParse(json['fecha_actualizacion'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id_ticket': idTicket,
        'asunto': asunto,
        'descripcion': descripcion,
        'estado': estado,
        'prioridad': prioridad,
        'respuesta_admin': respuestaAdmin,
        'imagen_adjunta': imagenAdjunta,
      };

  String get estadoLabel {
    switch (estado) {
      case 'en_progreso':
        return 'En progreso';
      case 'cerrado':
        return 'Cerrado';
      default:
        return 'Abierto';
    }
  }

  String get prioridadLabel {
    switch (prioridad) {
      case 'alta':
        return 'Alta';
      case 'baja':
        return 'Baja';
      default:
        return 'Media';
    }
  }
}
