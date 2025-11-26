class OrdenDespacho {
  final Ubicacion ubicacion;
  final Solicitante solicitante;
  final String descripcion;
  final String nivelPrioridad;
  final DateTime timestamp;

  OrdenDespacho({
    required this.ubicacion,
    required this.solicitante,
    required this.descripcion,
    required this.nivelPrioridad,
    required this.timestamp,
  });

  factory OrdenDespacho.fromJson(Map<String, dynamic> json) {
    return OrdenDespacho(
      ubicacion: Ubicacion.fromJson(json['data']['ubicacion']),
      solicitante: Solicitante.fromJson(json['data']['solicitante']),
      descripcion: json['data']['descripcion'] ?? '',
      nivelPrioridad: json['data']['nivelPrioridad'] ?? 'MEDIA',
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class Ubicacion {
  final int id;
  final double latitud;
  final double longitud;
  final DateTime fechaHora;

  Ubicacion({
    required this.id,
    required this.latitud,
    required this.longitud,
    required this.fechaHora,
  });

  factory Ubicacion.fromJson(Map<String, dynamic> json) {
    return Ubicacion(
      id: json['id'],
      latitud: json['latitud'].toDouble(),
      longitud: json['longitud'].toDouble(),
      fechaHora: DateTime.parse(json['fechaHora']),
    );
  }
}

class Solicitante {
  final int id;
  final String nombre;
  final String apellido;
  final String? nombre2;
  final String? apellido2;
  final DateTime fechaNacimiento;
  final String tipoDocumento;
  final String numeroDocumento;
  final List<dynamic> padecimientos;

  Solicitante({
    required this.id,
    required this.nombre,
    required this.apellido,
    this.nombre2,
    this.apellido2,
    required this.fechaNacimiento,
    required this.tipoDocumento,
    required this.numeroDocumento,
    required this.padecimientos,
  });

  factory Solicitante.fromJson(Map<String, dynamic> json) {
    return Solicitante(
      id: json['id'],
      nombre: json['nombre'],
      apellido: json['apellido'],
      nombre2: json['nombre2'],
      apellido2: json['apellido2'],
      fechaNacimiento: DateTime.parse(json['fechaNacimiento']),
      tipoDocumento: json['tipoDocumento'],
      numeroDocumento: json['numeroDocumento'],
      padecimientos: json['padecimientos'] ?? [],
    );
  }

  String get nombreCompleto {
    final nombres = [nombre, nombre2].where((n) => n != null && n.isNotEmpty).join(' ');
    final apellidos = [apellido, apellido2].where((a) => a != null && a.isNotEmpty).join(' ');
    return '$nombres $apellidos';
  }
}
