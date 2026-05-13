class Tarea {
  final int idTarea;
  final String descripcion;
  final bool completada;

  Tarea({
    required this.idTarea,
    required this.descripcion,
    required this.completada,
  });

  factory Tarea.fromJson(Map<String, dynamic> json) {
    return Tarea(
      idTarea: json['id_tarea'] ?? 0,
      descripcion: json['descripcion'] ?? '',
      completada: json['completada'] ?? false,
    );
  }
}

class Informe {
  final int id;
  final int idPaciente;
  final String titulo;
  final String texto;
  final String diagnostico;
  final String tratamiento;
  final DateTime fecha;
  final List<Tarea> tareas;
  // Datos del psicólogo que creó el informe
  final String? psicologoNombre;
  final String? psicologoFoto;

  Informe({
    required this.id,
    required this.idPaciente,
    required this.titulo,
    required this.texto,
    required this.diagnostico,
    required this.tratamiento,
    required this.fecha,
    required this.tareas,
    this.psicologoNombre,
    this.psicologoFoto,
  });

  factory Informe.fromJson(Map<String, dynamic> json) {
    // El backend devuelve un objeto 'psicologo' anidado
    final psicologo = json['psicologo'];
    
    var tareasList = json['tareas'] as List?;
    List<Tarea> tareasParsed = tareasList != null 
        ? tareasList.map((t) => Tarea.fromJson(t)).toList()
        : [];

    return Informe(
      id: json['id_informe'] ?? json['id'] ?? 0,
      idPaciente: json['id_paciente'] ?? 0,
      titulo: json['titulo_informe'] ?? json['titulo'] ?? 'Sin título',
      texto: json['texto_informe'] ?? json['contenido'] ?? json['texto'] ?? '',
      diagnostico: json['diagnostico'] ?? '',
      tratamiento: json['tratamiento'] ?? '',
      fecha: DateTime.tryParse(json['fecha_creacion'] ?? json['fecha'] ?? '') ??
          DateTime.now(),
      tareas: tareasParsed,
      psicologoNombre: psicologo is Map
          ? '${psicologo['nombre'] ?? ''}'.trim()
          : json['psicologo_nombre']?.toString(),
      psicologoFoto: psicologo is Map
          ? psicologo['foto_perfil']?.toString()
          : json['psicologo_foto']?.toString(),
    );
  }
}
