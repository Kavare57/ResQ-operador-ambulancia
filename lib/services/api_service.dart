import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:resq_operador_ambulancia/models/ambulancia.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.1.6:8000';
  static const storage = FlutterSecureStorage();

  /// Decodifica el JWT y extrae el payload (sin validar firma, solo lectura)
  static Map<String, dynamic>? decodeToken(String token) {
    try {
      print('🔐 [API_SERVICE] Decodificando token');
      final parts = token.split('.');
      if (parts.length != 3) {
        print('❌ [API_SERVICE] Token inválido - partes: ${parts.length}');
        return null;
      }

      final payload = parts[1];
      // Agregar padding si es necesario
      final normalized = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      print('📄 [API_SERVICE] Payload decodificado: $decoded');
      
      final result = jsonDecode(decoded) as Map<String, dynamic>;
      print('✅ [API_SERVICE] Token decodificado exitosamente');
      return result;
    } catch (e) {
      print('💥 [API_SERVICE] Error decodificando token: $e');
      return null;
    }
  }

  /// Obtiene el ID del operador desde el token
  static Future<int?> getOperadorIdFromToken() async {
    try {
      print('🎫 [API_SERVICE] Obteniendo ID desde token');
      final token = await getToken();
      if (token == null) {
        print('❌ [API_SERVICE] Token es null');
        return null;
      }

      final payload = decodeToken(token);
      if (payload == null) {
        print('❌ [API_SERVICE] Payload es null');
        return null;
      }

      final id = payload['id'] as int?;
      print('✅ [API_SERVICE] ID del operador: $id');
      return id;
    } catch (e) {
      print('💥 [API_SERVICE] Error obteniendo ID del operador: $e');
      return null;
    }
  }

  // Login de operador de ambulancia
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      print('🌐 [API_SERVICE] Iniciando login a $baseUrl/auth/login');
      print('📧 [API_SERVICE] Email: $email');
      
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'identificador': email,
          'contrasena': password,
        }),
      );

      print('📊 [API_SERVICE] Status code: ${response.statusCode}');
      print('📦 [API_SERVICE] Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ [API_SERVICE] Login exitoso, guardando token');
        // Guardar token en almacenamiento seguro
        await storage.write(key: 'token', value: data['access_token']);
        print('💾 [API_SERVICE] Token guardado');
        return {'success': true, 'data': data};
      } else {
        final error = jsonDecode(response.body);
        print('❌ [API_SERVICE] Login fallido: ${error['detail']}');
        return {'success': false, 'error': error['detail'] ?? 'Credenciales inválidas'};
      }
    } catch (e, stackTrace) {
      print('💥 [API_SERVICE] Error en login: $e');
      print('📚 [API_SERVICE] Stack trace: $stackTrace');
      return {'success': false, 'error': 'Error de conexión: $e'};
    }
  }

  // Obtener token guardado
  static Future<String?> getToken() async {
    return await storage.read(key: 'token');
  }

  // Eliminar token
  static Future<void> removeToken() async {
    await storage.delete(key: 'token');
  }

  // Guardar preferencia de mantener sesión
  static Future<void> setRememberMe(bool remember) async {
    await storage.write(key: 'remember_me', value: remember.toString());
    print('💾 [API_SERVICE] Remember me guardado: $remember');
  }

  // Obtener preferencia de mantener sesión
  static Future<bool> getRememberMe() async {
    final value = await storage.read(key: 'remember_me');
    final result = value == 'true';
    print('🔍 [API_SERVICE] Remember me: $result');
    return result;
  }

  // Limpiar sesión completa
  static Future<void> clearSession() async {
    await storage.delete(key: 'token');
    await storage.delete(key: 'remember_me');
    print('🧹 [API_SERVICE] Sesión limpiada');
  }

  // Verificar si hay sesión activa
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // Obtener perfil del usuario autenticado con ambulancia asignada
  static Future<Map<String, dynamic>> getProfileWithAmbulancia() async {
    try {
      print('🔍 [API_SERVICE] Obteniendo token');
      final token = await getToken();
      if (token == null) {
        print('❌ [API_SERVICE] No hay token guardado');
        return {'success': false, 'error': 'No hay sesión activa'};
      }

      print('🔓 [API_SERVICE] Decodificando token para obtener id_usuario');
      // Paso 1: Extraer id_usuario del token (el 'id' en el payload es el id_usuario)
      final usuarioId = await getOperadorIdFromToken();
      if (usuarioId == null) {
        print('❌ [API_SERVICE] No se pudo extraer id_usuario del token');
        return {'success': false, 'error': 'No se pudo extraer ID del usuario del token'};
      }
      print('✅ [API_SERVICE] id_usuario extraído del token: $usuarioId');

      // Paso 2: Obtener id_persona usando el endpoint /usuarios/me
      print('📡 [API_SERVICE] Llamando a GET /usuarios/me?id_usuario=$usuarioId');
      final usuarioResponse = await http.get(
        Uri.parse('$baseUrl/usuarios/me?id_usuario=$usuarioId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('📊 [API_SERVICE] Status code /usuarios/me: ${usuarioResponse.statusCode}');
      print('📦 [API_SERVICE] Response body /usuarios/me: ${usuarioResponse.body}');

      if (usuarioResponse.statusCode != 200) {
        print('❌ [API_SERVICE] Error al obtener id_persona');
        return {'success': false, 'error': 'Error al obtener información del usuario'};
      }

      final usuarioData = jsonDecode(usuarioResponse.body);
      final idPersona = usuarioData['id_persona'];
      
      if (idPersona == null) {
        print('❌ [API_SERVICE] Usuario no tiene id_persona asignado');
        return {'success': false, 'error': 'Usuario no tiene id_persona asignado'};
      }
      print('✅ [API_SERVICE] id_persona obtenido: $idPersona');

      // Paso 3: Obtener datos del operador usando id_persona
      print('📡 [API_SERVICE] Llamando a GET /operadores-ambulancia/$idPersona');
      final operadorResponse = await http.get(
        Uri.parse('$baseUrl/operadores-ambulancia/$idPersona'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('📊 [API_SERVICE] Status code operador: ${operadorResponse.statusCode}');
      print('📦 [API_SERVICE] Response body operador: ${operadorResponse.body}');

      if (operadorResponse.statusCode != 200) {
        final errorBody = operadorResponse.body;
        print('❌ [API_SERVICE] Error al obtener perfil del operador: $errorBody');
        return {'success': false, 'error': 'Error al obtener perfil del operador'};
      }

      final operadorData = jsonDecode(operadorResponse.body);
      print('✅ [API_SERVICE] Perfil del operador obtenido exitosamente');
      print('👤 [API_SERVICE] Operador: ${operadorData['nombre']} ${operadorData['apellido']}');
      print('🆔 [API_SERVICE] ID del operador: ${operadorData['id']}');

      // Paso 4: Obtener ambulancia asignada usando el nuevo endpoint directo
      print('📡 [API_SERVICE] Llamando a GET /operadores-ambulancia/${operadorData['id']}/ambulancia');
      final ambulanciaResponse = await http.get(
        Uri.parse('$baseUrl/operadores-ambulancia/${operadorData['id']}/ambulancia'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('📊 [API_SERVICE] Status code ambulancia: ${ambulanciaResponse.statusCode}');

      if (ambulanciaResponse.statusCode == 200) {
        final ambulanciaData = jsonDecode(ambulanciaResponse.body);
        print('🚑 [API_SERVICE] Ambulancia encontrada - ID: ${ambulanciaData['id']}, Placa: ${ambulanciaData['placa']}');
        
        // Obtener información completa de la ambulancia para incluir todos los campos
        print('📡 [API_SERVICE] Obteniendo detalles completos de ambulancia ID: ${ambulanciaData['id']}');
        final ambulanciaDetalleResponse = await http.get(
          Uri.parse('$baseUrl/ambulancias/${ambulanciaData['id']}'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        );
        
        if (ambulanciaDetalleResponse.statusCode == 200) {
          final ambulanciaCompleta = jsonDecode(ambulanciaDetalleResponse.body);
          print('✅ [API_SERVICE] Detalles completos de ambulancia obtenidos');
          operadorData['ambulancia'] = ambulanciaCompleta;
        } else {
          print('⚠️ [API_SERVICE] No se pudo obtener detalles completos, usando datos básicos');
          operadorData['ambulancia'] = ambulanciaData;
        }
      } else if (ambulanciaResponse.statusCode == 404) {
        print('ℹ️ [API_SERVICE] No se encontró ambulancia asignada al operador');
        operadorData['ambulancia'] = null;
      } else {
        print('⚠️ [API_SERVICE] Error al obtener ambulancia: ${ambulanciaResponse.statusCode}');
        operadorData['ambulancia'] = null;
      }

      return {'success': true, 'data': operadorData};
    } catch (e, stackTrace) {
      print('💥 [API_SERVICE] Error en getProfileWithAmbulancia: $e');
      print('📚 [API_SERVICE] Stack trace: $stackTrace');
      return {'success': false, 'error': 'Error de conexión: $e'};
    }
  }

  // Obtener perfil del usuario autenticado
  static Future<Map<String, dynamic>> getProfile() async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'error': 'No hay sesión activa'};
      }

      // Extraer ID del token
      final operadorId = await getOperadorIdFromToken();
      if (operadorId == null) {
        return {'success': false, 'error': 'No se pudo extraer ID del operador del token'};
      }

      final response = await http.get(
        Uri.parse('$baseUrl/operadores-ambulancia/$operadorId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'error': 'Error al obtener perfil'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Error de conexión: $e'};
    }
  }

  // Logout
  static Future<void> logout() async {
    await removeToken();
  }

  // Obtener información del WebSocket
  static Future<Map<String, dynamic>> getWebSocketInfo() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/info-websocket-ambulancias/websocket-info'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'error': 'Error al obtener información del WebSocket'};
      }
    } catch (e) {
      return {'success': false, 'error': 'Error de conexión: $e'};
    }
  }

  // Vincular operador de ambulancia por placa
  static Future<Map<String, dynamic>> vincularOperadorPorPlaca({
    required String placa,
    required int idOperador,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return {'success': false, 'error': 'No hay sesión activa'};
      }

      final response = await http.put(
        Uri.parse('$baseUrl/ambulancias/vincular-operador-por-placa'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'placa': placa,
          'id_operador_ambulancia': idOperador,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'success': true, 'data': data};
      } else {
        final error = jsonDecode(response.body);
        return {
          'success': false,
          'error': error['detail'] ?? 'Error al vincular ambulancia'
        };
      }
    } catch (e) {
      return {'success': false, 'error': 'Error de conexión: $e'};
    }
  }
}
