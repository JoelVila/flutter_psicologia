class Resena {
  final int id;
  final int puntuacion;
  final String comentario;
  final DateTime fecha;
  final String pacienteNombre;

  Resena({
    required this.id,
    required this.puntuacion,
    required this.comentario,
    required this.fecha,
    required this.pacienteNombre,
  });

  factory Resena.fromJson(Map<String, dynamic> json) {
    return Resena(
      id: json['id'],
      puntuacion: json['puntuacion'],
      comentario: json['comentario'] ?? '',
      fecha: DateTime.parse(json['fecha']),
      pacienteNombre: json['paciente_nombre'] ?? 'Paciente',
    );
  }
}
