import 'package:resq_operador_ambulancia/services/websocket_service.dart';

class LocationService {
  WebSocketService? _webSocketService;
  bool _isConnected = false;

  bool get isConnected => _isConnected;

  /// Conectar al WebSocket y comenzar a enviar ubicación
  Future<void> connectAndSendLocation({
    required String ambulanciaId,
    required String wsUrl,
    required Function(String) onError,
    Function(Map<String, dynamic>)? onOrdenDespacho,
  }) async {
    try {
      _webSocketService = WebSocketService(
        onError: onError,
        onOrdenDespacho: onOrdenDespacho,
      );
      await _webSocketService!.connect(
        ambulanciaId: ambulanciaId,
        wsUrl: wsUrl,
      );
      _isConnected = true;
    } catch (e) {
      _isConnected = false;
      rethrow;
    }
  }

  /// Desconectar del WebSocket
  Future<void> disconnect() async {
    _isConnected = false;
    await _webSocketService?.disconnect();
    _webSocketService = null;
  }

  /// Limpiar recurso
  void dispose() {
    disconnect();
  }
}
