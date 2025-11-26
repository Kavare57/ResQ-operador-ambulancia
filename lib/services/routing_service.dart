import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

class RoutingService {
  // TODO: Reemplazar con tu API Key de Google Maps
  static const String _googleMapsApiKey = 'TU_API_KEY_AQUI';
  
  final PolylinePoints _polylinePoints = PolylinePoints();

  /// Obtiene la ruta óptima entre dos puntos usando Google Directions API
  Future<List<LatLng>> obtenerRutaOptima({
    required double origenLat,
    required double origenLng,
    required double destinoLat,
    required double destinoLng,
  }) async {
    try {
      print('🗺️ [ROUTING] Solicitando ruta desde Google Directions API');
      print('  Origen: $origenLat, $origenLng');
      print('  Destino: $destinoLat, $destinoLng');

      // Construir URL de Google Directions API
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json'
        '?origin=$origenLat,$origenLng'
        '&destination=$destinoLat,$destinoLng'
        '&mode=driving'
        '&alternatives=false'
        '&key=$_googleMapsApiKey',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' && data['routes'].isNotEmpty) {
          // Extraer el polyline encoded
          final route = data['routes'][0];
          final polylineEncoded = route['overview_polyline']['points'] as String;

          print('✅ [ROUTING] Ruta obtenida de Google Directions');
          print('  Distancia: ${route['legs'][0]['distance']['text']}');
          print('  Duración: ${route['legs'][0]['duration']['text']}');

          // Decodificar polyline usando flutter_polyline_points
          final List<PointLatLng> result = 
              _polylinePoints.decodePolyline(polylineEncoded);

          // Convertir a LatLng
          final List<LatLng> rutaPuntos = result.map((point) {
            return LatLng(point.latitude, point.longitude);
          }).toList();

          print('✅ [ROUTING] Polyline decodificado: ${rutaPuntos.length} puntos');
          return rutaPuntos;
        } else {
          print('⚠️ [ROUTING] Google Directions API status: ${data['status']}');
          throw Exception('No se encontró una ruta válida');
        }
      } else {
        print('❌ [ROUTING] Error HTTP ${response.statusCode}');
        throw Exception('Error al obtener la ruta: ${response.statusCode}');
      }
    } catch (e) {
      print('💥 [ROUTING] Error obteniendo ruta: $e');
      // Retornar ruta de fallback (línea recta)
      return _generarRutaFallback(origenLat, origenLng, destinoLat, destinoLng);
    }
  }

  /// Genera una ruta de fallback (línea recta) si Google Directions falla
  List<LatLng> _generarRutaFallback(
    double origenLat,
    double origenLng,
    double destinoLat,
    double destinoLng,
  ) {
    print('⚠️ [ROUTING] Usando ruta de fallback (línea recta)');
    return [
      LatLng(origenLat, origenLng),
      LatLng(destinoLat, destinoLng),
    ];
  }

  /// Obtiene la ruta usando OpenStreetMap Routing Service (alternativa gratuita)
  Future<List<LatLng>> obtenerRutaOSRM({
    required double origenLat,
    required double origenLng,
    required double destinoLat,
    required double destinoLng,
  }) async {
    try {
      print('🗺️ [ROUTING] Solicitando ruta desde OSRM');
      print('  Origen: $origenLat, $origenLng');
      print('  Destino: $destinoLat, $destinoLng');

      // Usar OSRM Demo Server (para producción, usar servidor propio)
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '$origenLng,$origenLat;$destinoLng,$destinoLat'
        '?overview=full&geometries=geojson',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['code'] == 'Ok' && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final coordinates = route['geometry']['coordinates'] as List;

          print('✅ [ROUTING] Ruta obtenida de OSRM');
          print('  Distancia: ${(route['distance'] / 1000).toStringAsFixed(2)} km');
          print('  Duración: ${(route['duration'] / 60).toStringAsFixed(0)} min');

          // Convertir coordenadas [lng, lat] a LatLng
          final List<LatLng> rutaPuntos = coordinates.map((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();

          print('✅ [ROUTING] Ruta decodificada: ${rutaPuntos.length} puntos');
          return rutaPuntos;
        } else {
          print('⚠️ [ROUTING] OSRM status: ${data['code']}');
          throw Exception('No se encontró una ruta válida');
        }
      } else {
        print('❌ [ROUTING] Error HTTP ${response.statusCode}');
        throw Exception('Error al obtener la ruta: ${response.statusCode}');
      }
    } catch (e) {
      print('💥 [ROUTING] Error obteniendo ruta OSRM: $e');
      // Retornar ruta de fallback (línea recta)
      return _generarRutaFallback(origenLat, origenLng, destinoLat, destinoLng);
    }
  }
}
