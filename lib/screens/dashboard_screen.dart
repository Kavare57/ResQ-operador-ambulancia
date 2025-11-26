import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:resq_operador_ambulancia/providers/auth_provider.dart';
import 'package:resq_operador_ambulancia/services/location_service.dart';
import 'package:resq_operador_ambulancia/services/api_service.dart';
import 'package:resq_operador_ambulancia/services/routing_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:resq_operador_ambulancia/models/orden_despacho.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  MapController? _mapController;
  Position? _currentPosition;
  bool _isAvailable = false;
  bool _isLoadingLocation = true;
  bool _isLoadingWebSocket = false;
  String? _ambulanciaPlaca;
  int? _ambulanciaId;
  late LocationService _locationService;
  late RoutingService _routingService;
  String? _webSocketUrl;
  OrdenDespacho? _ordenActual;
  List<LatLng> _rutaPolyline = [];
  bool _mostrandoRuta = false;
  Timer? _locationUpdateTimer;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _locationService = LocationService();
    _routingService = RoutingService();
    _initializeLocation();
    _fetchWebSocketInfo();
    _loadOperadorData();
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    _mapController?.dispose();
    _locationService.dispose();
    super.dispose();
  }

  Future<void> _fetchWebSocketInfo() async {
    try {
      final result = await ApiService.getWebSocketInfo();
      if (result['success']) {
        setState(() {
          _webSocketUrl = result['data']['websocket_url'];
        });
      }
    } catch (e) {
      print('Error obteniendo info de WebSocket: $e');
    }
  }

  Future<void> _loadOperadorData() async {
    try {
      final authProvider = context.read<AuthProvider>();
      final user = authProvider.user;

      if (user != null) {
        // Cargar información de ambulancia asignada si existe
        if (user.ambulancia != null) {
          setState(() {
            _ambulanciaPlaca = user.ambulancia?['placa'];
            _ambulanciaId = user.ambulancia?['id'];
          });
        }
      }
    } catch (e) {
      print('Error cargando datos del operador: $e');
    }
  }

  Future<void> _initializeLocation() async {
    try {
      final hasPermission = await _checkLocationPermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Se necesita permiso de ubicación'),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() {
          _isLoadingLocation = false;
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );

      if (mounted) {
        setState(() {
          _currentPosition = position;
          _isLoadingLocation = false;
        });

        // Mover el mapa a la ubicación actual
        if (_mapController != null) {
          _mapController!.move(
            LatLng(position.latitude, position.longitude),
            15.0,
          );
        }

        // Iniciar actualización periódica de la ubicación
        _startLocationUpdates();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al obtener ubicación: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<bool> _checkLocationPermission() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      final result = await Geolocator.requestPermission();
      return result == LocationPermission.whileInUse ||
          result == LocationPermission.always;
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  void _startLocationUpdates() {
    print('🔄 [DASHBOARD] Iniciando actualizaciones de ubicación cada 5 segundos');
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.best,
        );
        
        if (mounted) {
          setState(() {
            _currentPosition = position;
          });
          
          // Si hay una orden activa, recalcular la ruta con la nueva posición
          if (_ordenActual != null) {
            await _calcularYMostrarRuta(_ordenActual!);
          }
          
          print('📍 [DASHBOARD] Ubicación actualizada: ${position.latitude}, ${position.longitude}');
        }
      } catch (e) {
        print('⚠️ [DASHBOARD] Error actualizando ubicación: $e');
      }
    });
  }

  void _toggleAvailability() async {
    if (_ambulanciaPlaca == null || _ambulanciaPlaca!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, vincula una ambulancia primero'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_webSocketUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: No se pudo obtener la información del WebSocket'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoadingWebSocket = true;
    });

    try {
      // Invertir disponibilidad
      final newAvailability = !_isAvailable;
      print('🔄 [DASHBOARD] Cambiando disponibilidad de $_isAvailable a $newAvailability');

      if (newAvailability && _ambulanciaId != null) {
        // Activar disponibilidad: Conectar al WebSocket
        print('✅ [DASHBOARD] Conectando al WebSocket...');
        await _locationService.connectAndSendLocation(
          ambulanciaId: _ambulanciaId.toString(),
          wsUrl: _webSocketUrl!,
          onError: (error) {
            if (mounted) {
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error de conexión: $error'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          onOrdenDespacho: _handleOrdenDespacho,
        );
        print('✅ [DASHBOARD] Conectado exitosamente');
      } else {
        // Desactivar disponibilidad: Desconectar del WebSocket
        print('❌ [DASHBOARD] Desconectando del WebSocket...');
        await _locationService.disconnect();
        print('❌ [DASHBOARD] Desconectado exitosamente');
        
        // Limpiar orden actual y ruta
        setState(() {
          _ordenActual = null;
          _rutaPolyline = [];
          _mostrandoRuta = false;
        });
      }

      if (mounted) {
        setState(() {
          _isAvailable = newAvailability;
          _isLoadingWebSocket = false;
        });
        print('📱 [DASHBOARD] Estado actualizado: $_isAvailable');
      }
    } catch (e) {
      print('💥 [DASHBOARD] Error en toggle: $e');
      if (mounted) {
        setState(() {
          _isLoadingWebSocket = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showChangeAmbulanciaDialog() {
    final placaController = TextEditingController(text: _ambulanciaPlaca ?? '');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Vincular Ambulancia'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: placaController,
                decoration: const InputDecoration(
                  hintText: 'Ingresa la placa de la ambulancia',
                  border: OutlineInputBorder(),
                  labelText: 'Placa (ej: ABC-123)',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Ingresa la placa exacta de la ambulancia que deseas usar.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () async {
                final placa = placaController.text.trim();
                if (placa.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Por favor ingresa una placa válida'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.pop(context);
                await _vincularAmbulancia(placa);
              },
              child: const Text('Vincular'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _vincularAmbulancia(String placa) async {
    // Mostrar loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Vinculando ambulancia...'),
          ],
        ),
      ),
    );

    try {
      final authProvider = context.read<AuthProvider>();
      final operadorId = authProvider.user?.id;

      if (operadorId == null) {
        throw Exception('No se pudo obtener el ID del operador');
      }

      final result = await ApiService.vincularOperadorPorPlaca(
        placa: placa,
        idOperador: operadorId,
      );

      if (mounted) {
        Navigator.pop(context); // Cerrar loading dialog

        if (result['success']) {
          final ambulancia = result['data'];
          setState(() {
            _ambulanciaPlaca = ambulancia['placa'];
            _ambulanciaId = ambulancia['id'];
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Ambulancia ${placa} vinculada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${result['error']}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Cerrar loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al vincular: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _handleOrdenDespacho(Map<String, dynamic> data) {
    try {
      print('🚨 [DASHBOARD] Procesando orden de despacho');
      
      final orden = OrdenDespacho.fromJson(data);
      
      setState(() {
        _ordenActual = orden;
        _mostrandoRuta = true;
      });

      // Calcular y mostrar ruta
      _calcularYMostrarRuta(orden);

      // Mostrar notificación
      _mostrarNotificacionOrden(orden);

    } catch (e) {
      print('💥 [DASHBOARD] Error procesando orden de despacho: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al procesar orden: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _calcularYMostrarRuta(OrdenDespacho orden) async {
    if (_currentPosition == null) {
      print('⚠️ [DASHBOARD] No hay posición actual para calcular ruta');
      return;
    }

    try {
      print('🗺️ [DASHBOARD] Calculando ruta óptima por calles...');
      print('  Origen: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
      print('  Destino: ${orden.ubicacion.latitud}, ${orden.ubicacion.longitud}');

      // Usar OSRM (OpenStreetMap Routing Machine) - Servicio gratuito
      // Alternativa: usar obtenerRutaOptima() si tienes Google Maps API Key
      final rutaPuntos = await _routingService.obtenerRutaOSRM(
        origenLat: _currentPosition!.latitude,
        origenLng: _currentPosition!.longitude,
        destinoLat: orden.ubicacion.latitud,
        destinoLng: orden.ubicacion.longitud,
      );

      setState(() {
        _rutaPolyline = rutaPuntos;
      });

      print('🗺️ [DASHBOARD] Ajustando cámara para mostrar la ruta completa');
      if (_mapController != null && rutaPuntos.isNotEmpty) {
        // Calcular bounds de toda la ruta
        double minLat = rutaPuntos.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
        double maxLat = rutaPuntos.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
        double minLng = rutaPuntos.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
        double maxLng = rutaPuntos.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);

        _mapController!.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds(
              LatLng(minLat, minLng),
              LatLng(maxLat, maxLng),
            ),
            padding: const EdgeInsets.all(50),
          ),
        );
      }

      print('✅ [DASHBOARD] Ruta óptima calculada con ${rutaPuntos.length} puntos');
    } catch (e) {
      print('💥 [DASHBOARD] Error calculando ruta: $e');
    }
  }

  void _mostrarNotificacionOrden(OrdenDespacho orden) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.emergency,
              color: _getPrioridadColor(orden.nivelPrioridad),
            ),
            const SizedBox(width: 8),
            const Text('Nueva Emergencia'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Prioridad: ${orden.nivelPrioridad}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _getPrioridadColor(orden.nivelPrioridad),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Paciente: ${orden.solicitante.nombreCompleto}',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text('Documento: ${orden.solicitante.numeroDocumento}'),
              const SizedBox(height: 12),
              const Text(
                'Descripción:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(orden.descripcion),
              const SizedBox(height: 12),
              Text(
                'Ubicación:',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                'Lat: ${orden.ubicacion.latitud.toStringAsFixed(6)}\n'
                'Lng: ${orden.ubicacion.longitud.toStringAsFixed(6)}',
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
            ),
            child: const Text(
              'Entendido',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Color _getPrioridadColor(String prioridad) {
    switch (prioridad.toUpperCase()) {
      case 'ALTA':
        return Colors.red;
      case 'MEDIA':
        return Colors.orange;
      case 'BAJA':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  void _showProfileDialog() {
    Navigator.of(context).pushNamed('/profile');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Mapa
          _isLoadingLocation
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : _currentPosition != null && _mapController != null
                  ? FlutterMap(
                      mapController: _mapController!,
                      options: MapOptions(
                        center: LatLng(
                          _currentPosition!.latitude,
                          _currentPosition!.longitude,
                        ),
                        zoom: 15.0,
                        interactiveFlags: InteractiveFlag.all,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName:
                              'com.resq.operador_ambulancia',
                        ),
                        // Polyline para la ruta
                        if (_mostrandoRuta && _rutaPolyline.isNotEmpty)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: _rutaPolyline,
                                strokeWidth: 4,
                                color: Colors.blue,
                              ),
                            ],
                          ),
                        MarkerLayer(
                          markers: [
                            // Marcador de la ambulancia (posición actual)
                            Marker(
                              point: LatLng(
                                _currentPosition!.latitude,
                                _currentPosition!.longitude,
                              ),
                              width: 50,
                              height: 50,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.deepOrange,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.3),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.local_hospital,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                            // Marcador de la emergencia (si existe orden)
                            if (_ordenActual != null)
                              Marker(
                                point: LatLng(
                                  _ordenActual!.ubicacion.latitud,
                                  _ordenActual!.ubicacion.longitud,
                                ),
                                width: 50,
                                height: 50,
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _getPrioridadColor(_ordenActual!.nivelPrioridad),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.3),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.emergency,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    )
                  : const Center(
                      child: Text('No se pudo obtener la ubicación'),
                    ),

          // Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 12,
                left: 16,
                right: 16,
                bottom: 12,
              ),
              decoration: BoxDecoration(
                color: Colors.deepOrange,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Placa de ambulancia
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.deepOrange, width: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.directions_car,
                          color: Colors.deepOrange,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _ambulanciaPlaca ?? 'Sin vinc.',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.deepOrange,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _showChangeAmbulanciaDialog,
                          child: const Icon(
                            Icons.edit,
                            color: Colors.deepOrange,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Botones de perfil y cerrar sesión
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.person, color: Colors.white),
                        onPressed: _showProfileDialog,
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout, color: Colors.white),
                        onPressed: () async {
                          final authProvider =
                              context.read<AuthProvider>();
                          await authProvider.logout();

                          if (context.mounted) {
                            Navigator.of(context)
                                .pushReplacementNamed('/login');
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Panel de información de orden activa
          if (_ordenActual != null)
            Positioned(
              bottom: 100,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.emergency,
                          color: _getPrioridadColor(_ordenActual!.nivelPrioridad),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Emergencia Activa',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: _getPrioridadColor(_ordenActual!.nivelPrioridad),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getPrioridadColor(_ordenActual!.nivelPrioridad),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _ordenActual!.nivelPrioridad,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Text(
                      'Paciente: ${_ordenActual!.solicitante.nombreCompleto}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _ordenActual!.descripcion,
                      style: TextStyle(color: Colors.grey.shade700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),

          // Botón de disponibilidad en la parte inferior
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: GestureDetector(
              onTap: _isLoadingWebSocket ? null : _toggleAvailability,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: _isLoadingWebSocket
                      ? Colors.grey
                      : (_isAvailable ? Colors.green : Colors.red),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isLoadingWebSocket)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                          strokeWidth: 2,
                        ),
                      )
                    else
                      Icon(
                        _isAvailable ? Icons.check_circle : Icons.cancel,
                        color: Colors.white,
                        size: 24,
                      ),
                    const SizedBox(width: 12),
                    Text(
                      _isLoadingWebSocket
                          ? 'Procesando...'
                          : (_isAvailable
                              ? 'Disponible - Conectado'
                              : 'No Disponible - Desconectado'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}