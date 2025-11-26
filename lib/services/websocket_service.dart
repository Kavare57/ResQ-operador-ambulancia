import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:geolocator/geolocator.dart';

class WebSocketService {
  WebSocketChannel? _channel;
  bool _isConnected = false;
  late Function(String) _onError;
  Function(Map<String, dynamic>)? _onOrdenDespacho;

  bool get isConnected => _isConnected;

  /// Inicializar el servicio con callbacks
  WebSocketService({
    required Function(String) onError,
    Function(Map<String, dynamic>)? onOrdenDespacho,
  }) {
    _onError = onError;
    _onOrdenDespacho = onOrdenDespacho;
  }

  /// Conectar al WebSocket de ambulancias
  Future<void> connect({
    required String ambulanciaId,
    required String wsUrl,
  }) async {
    try {
      // Reemplazar {id_ambulancia} en la URL
      final finalUrl = wsUrl.replaceFirst('{id_ambulancia}', ambulanciaId);
      
      _channel = WebSocketChannel.connect(Uri.parse(finalUrl));
      _isConnected = true;

      // Escuchar mensajes entrantes
      _channel?.stream.listen(
        (message) {
          _handleIncomingMessage(message);
        },
        onError: (error) {
          print('❌ [WEBSOCKET] Error en stream: $error');
          _onError('Error en WebSocket: $error');
        },
        onDone: () {
          print('ℹ️ [WEBSOCKET] Conexión cerrada');
          _isConnected = false;
        },
      );

      // Comenzar a enviar ubicación
      _startSendingLocation();
    } catch (e) {
      _isConnected = false;
      _onError('Error al conectar: $e');
      rethrow;
    }
  }

  /// Manejar mensajes entrantes del WebSocket
  void _handleIncomingMessage(dynamic message) {
    try {
      print('📨 [WEBSOCKET] Mensaje recibido: $message');
      
      final data = jsonDecode(message);
      
      // Verificar si es una orden de despacho
      if (data['type'] == 'orden_despacho' && _onOrdenDespacho != null) {
        print('🚨 [WEBSOCKET] Orden de despacho recibida');
        _onOrdenDespacho!(data);
      }
    } catch (e) {
      print('💥 [WEBSOCKET] Error procesando mensaje: $e');
      _onError('Error procesando mensaje: $e');
    }
  }

  /// Enviar ubicación continuamente
  void _startSendingLocation() {
    Future.doWhile(() async {
      if (!_isConnected || _channel == null) {
        return false;
      }

      try {
        // Obtener ubicación actual
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.best,
        );

        // Crear payload según el formato esperado por el backend
        final payload = {
          'ubicacion': {
            'latitud': position.latitude,
            'longitud': position.longitude,
          }
        };

        // Enviar al WebSocket
        _channel?.sink.add(jsonEncode(payload));

        // Esperar 5 segundos antes del siguiente envío
        await Future.delayed(const Duration(seconds: 5));

        return true; // Continuar el loop
      } catch (e) {
        _onError('Error enviando ubicación: $e');
        return false; // Salir del loop en caso de error
      }
    });
  }

  /// Desconectar del WebSocket
  Future<void> disconnect() async {
    _isConnected = false;
    await _channel?.sink.close();
    _channel = null;
  }

  /// Limpiar recurso
  void dispose() {
    disconnect();
  }
}
