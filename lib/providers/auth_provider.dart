import 'package:flutter/material.dart';
import 'package:resq_operador_ambulancia/models/user.dart';
import 'package:resq_operador_ambulancia/services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  String? _error;
  bool _isAuthenticated = false;
  bool _isInitialized = false;

  // Getters
  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _isAuthenticated;
  bool get isInitialized => _isInitialized;

  // Obtener token
  Future<String?> getToken() async {
    return await ApiService.getToken();
  }

  // Inicializar - verificar si hay sesión activa
  Future<void> initialize() async {
    if (_isInitialized) return;

    debugPrint('🔄 [AUTH_PROVIDER] Inicializando...');
    _isLoading = true;

    try {
      // Verificar si el usuario quiere mantener la sesión
      final rememberMe = await ApiService.getRememberMe();
      debugPrint('🔐 [AUTH_PROVIDER] Remember me: $rememberMe');

      if (!rememberMe) {
        // Si no está activado "mantener sesión", limpiar todo
        debugPrint('🧹 [AUTH_PROVIDER] Remember me desactivado, limpiando sesión');
        await ApiService.clearSession();
        _isAuthenticated = false;
        _user = null;
      } else {
        // Si está activado, verificar sesión
        final isLoggedIn = await ApiService.isLoggedIn();
        debugPrint('🔍 [AUTH_PROVIDER] isLoggedIn: $isLoggedIn');
        
        if (isLoggedIn) {
          final token = await ApiService.getToken();
          debugPrint('🎫 [AUTH_PROVIDER] Token encontrado');
          
          final result = await ApiService.getProfileWithAmbulancia();
          debugPrint('📥 [AUTH_PROVIDER] Resultado perfil: ${result['success']}');
          
          if (result['success']) {
            // Agregar el token a los datos
            final completeData = result['data'];
            completeData['access_token'] = token;
            
            _user = User.fromJson(completeData);
            _isAuthenticated = true;
            _error = null;
            debugPrint('✅ [AUTH_PROVIDER] Usuario cargado: ${_user?.nombre}');
          } else {
            _isAuthenticated = false;
            _user = null;
            debugPrint('❌ [AUTH_PROVIDER] Error obteniendo perfil: ${result['error']}');
            // Limpiar sesión si falla
            await ApiService.clearSession();
          }
        } else {
          debugPrint('ℹ️ [AUTH_PROVIDER] No hay sesión activa');
        }
      }
    } catch (e, stackTrace) {
      _error = 'Error al inicializar: $e';
      _isAuthenticated = false;
      debugPrint('💥 [AUTH_PROVIDER] Error en initialize: $e');
      debugPrint('📚 [AUTH_PROVIDER] Stack trace: $stackTrace');
    }

    _isLoading = false;
    _isInitialized = true;
    Future.microtask(() => notifyListeners());
    debugPrint('🏁 [AUTH_PROVIDER] Initialize completado. Autenticado: $_isAuthenticated');
  }

  // Registrarse - DESHABILITADO: El backend no tiene endpoint de registro para operadores
  // Los operadores se crean desde el panel administrativo
  // Future<bool> register({...}) async { ... }

  // Login
  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    debugPrint('🔐 [AUTH_PROVIDER] Iniciando login');
    debugPrint('💾 [AUTH_PROVIDER] Remember me: $rememberMe');
    _isLoading = true;
    _error = null;
    Future.microtask(() => notifyListeners());

    try {
      // Validaciones
      if (email.isEmpty || password.isEmpty) {
        _error = 'Por favor completa todos los campos';
        _isLoading = false;
        Future.microtask(() => notifyListeners());
        debugPrint('❌ [AUTH_PROVIDER] Campos vacíos');
        return false;
      }

      debugPrint('📡 [AUTH_PROVIDER] Llamando a ApiService.login');
      final result = await ApiService.login(
        email: email,
        password: password,
      );

      debugPrint('📥 [AUTH_PROVIDER] Respuesta recibida: ${result['success']}');

      if (result['success']) {
        debugPrint('✅ [AUTH_PROVIDER] Login exitoso, creando usuario temporal');
        
        // Guardar preferencia de mantener sesión
        await ApiService.setRememberMe(rememberMe);
        debugPrint('💾 [AUTH_PROVIDER] Preferencia remember me guardada: $rememberMe');
        
        // Crear usuario temporal con token
        _user = User.fromJson(result['data']);
        _isAuthenticated = true;
        _error = null;

        debugPrint('📡 [AUTH_PROVIDER] Obteniendo perfil completo con ambulancia');
        // Obtener información completa del operador con ambulancia
        final profileResult = await ApiService.getProfileWithAmbulancia();
        debugPrint('📥 [AUTH_PROVIDER] Perfil recibido: ${profileResult['success']}');
        
        if (profileResult['success']) {
          debugPrint('✅ [AUTH_PROVIDER] Actualizando usuario con datos completos');
          // Actualizar usuario con información completa incluyendo ambulancia
          final completeData = profileResult['data'];
          // Mantener el token en la información
          completeData['access_token'] = result['data']['access_token'];
          _user = User.fromJson(completeData);
          debugPrint('👤 [AUTH_PROVIDER] Usuario: ${_user?.nombre}, Ambulancia: ${_user?.ambulancia?['placa']}');
        } else {
          debugPrint('⚠️ [AUTH_PROVIDER] No se pudo obtener perfil completo: ${profileResult['error']}');
        }

        _isLoading = false;
        Future.microtask(() => notifyListeners());
        debugPrint('🎉 [AUTH_PROVIDER] Login completado exitosamente');
        return true;
      } else {
        _error = result['error'] ?? 'Error en el login';
        _isLoading = false;
        Future.microtask(() => notifyListeners());
        debugPrint('❌ [AUTH_PROVIDER] Login fallido: $_error');
        return false;
      }
    } catch (e, stackTrace) {
      _error = 'Error inesperado: $e';
      _isLoading = false;
      Future.microtask(() => notifyListeners());
      debugPrint('💥 [AUTH_PROVIDER] Error crítico: $e');
      debugPrint('📚 [AUTH_PROVIDER] Stack trace: $stackTrace');
      return false;
    }
  }

  // Logout
  Future<void> logout() async {
    _isLoading = true;
    Future.microtask(() => notifyListeners());

    try {
      // Limpiar completamente la sesión (token y remember_me)
      await ApiService.clearSession();
      
      _user = null;
      _isAuthenticated = false;
      _error = null;
    } catch (e) {
      _error = 'Error al cerrar sesión: $e';
    }

    _isLoading = false;
    Future.microtask(() => notifyListeners());
  }

  // Limpiar error
  void clearError() {
    _error = null;
    Future.microtask(() => notifyListeners());
  }
}
