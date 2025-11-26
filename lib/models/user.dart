class User {
  final int id;
  final String nombre;
  final String? nombre2;
  final String email;
  final String? telefono;
  final String? apellido;
  final String? apellido2;
  final String? estado;
  final String token;
  final bool? disponibilidad;
  final String? licencia;
  final Map<String, dynamic>? ambulancia;
  final String? tipoDocumento;
  final String? numeroDocumento;
  final DateTime? fechaNacimiento;

  User({
    required this.id,
    required this.nombre,
    this.nombre2,
    required this.email,
    this.telefono,
    this.apellido,
    this.apellido2,
    this.estado,
    required this.token,
    this.disponibilidad,
    this.licencia,
    this.ambulancia,
    this.tipoDocumento,
    this.numeroDocumento,
    this.fechaNacimiento,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? 0,
      nombre: json['nombre'] ?? '',
      nombre2: json['nombre2'],
      email: json['email'] ?? '',
      telefono: json['telefono'],
      apellido: json['apellido'],
      apellido2: json['apellido2'],
      estado: json['estado'],
      token: json['access_token'] ?? json['token'] ?? '',
      disponibilidad: json['disponibilidad'],
      licencia: json['licencia'],
      ambulancia: json['ambulancia'],
      tipoDocumento: json['tipoDocumento'],
      numeroDocumento: json['numeroDocumento'],
      fechaNacimiento: json['fechaNacimiento'] != null
          ? DateTime.parse(json['fechaNacimiento'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'nombre2': nombre2,
      'email': email,
      'telefono': telefono,
      'apellido': apellido,
      'apellido2': apellido2,
      'estado': estado,
      'token': token,
      'disponibilidad': disponibilidad,
      'licencia': licencia,
      'ambulancia': ambulancia,
      'tipoDocumento': tipoDocumento,
      'numeroDocumento': numeroDocumento,
      'fechaNacimiento': fechaNacimiento?.toIso8601String(),
    };
  }
}
