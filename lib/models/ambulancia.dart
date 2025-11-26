class Ambulancia {
  final int id;
  final String placa;
  final String tipoAmbulancia;
  final bool disponibilidad;
  final Map<String, dynamic>? ubicacion;
  final int? id_operador_ambulancia;

  Ambulancia({
    required this.id,
    required this.placa,
    required this.tipoAmbulancia,
    required this.disponibilidad,
    this.ubicacion,
    this.id_operador_ambulancia,
  });

  factory Ambulancia.fromJson(Map<String, dynamic> json) {
    return Ambulancia(
      id: json['id'] ?? 0,
      placa: json['placa'] ?? '',
      tipoAmbulancia: json['tipoAmbulancia'] ?? '',
      disponibilidad: json['disponibilidad'] ?? false,
      ubicacion: json['ubicacion'],
      id_operador_ambulancia: json['id_operador_ambulancia'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'placa': placa,
      'tipoAmbulancia': tipoAmbulancia,
      'disponibilidad': disponibilidad,
      'ubicacion': ubicacion,
      'id_operador_ambulancia': id_operador_ambulancia,
    };
  }
}
