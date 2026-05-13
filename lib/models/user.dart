class User {
  final String? id;
  final String email;
  final String userType; // 'paciente' o 'psicologo'
  final String? token;
  final String? nombre;
  final String? apellido;
  final String? telefono;
  final int? edad;

  User({
    this.id,
    required this.email,
    required this.userType,
    this.token,
    this.nombre,
    this.apellido,
    this.telefono,
    this.edad,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString(),
      email: json['email'] ?? json['correo_electronico'] ?? '',
      userType: json['user_type'] ?? json['userType'] ?? json['role'] ?? '',
      token: json['token'] ?? json['access_token'],
      nombre: json['nombre'],
      apellido: json['apellido'],
      telefono: json['telefono'],
      edad: json['edad'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'user_type': userType,
      'token': token,
      'nombre': nombre,
      'apellido': apellido,
      'telefono': telefono,
      'edad': edad,
    };
  }

  // Nombre completo para mostrar
  String get nombreCompleto {
    if (nombre != null && apellido != null) {
      return '$nombre $apellido';
    }
    return nombre ?? email.split('@').first;
  }
}
