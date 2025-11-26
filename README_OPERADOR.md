# ResQ - Operador Ambulancia (Flutter)

Aplicación móvil Flutter para operadores de ambulancia del sistema ResQ.

## 🎯 Características Implementadas

### ✅ Autenticación (Completada)
- **Login** - Iniciar sesión con correo y contraseña
- **Register** - Crear nueva cuenta como operador de ambulancia
- **JWT Authentication** - Almacenamiento seguro de tokens
- **Sesión Persistente** - Mantener sesión entre reinicios de app
- **Splash Screen** - Verificación automática de autenticación

### 📱 Interfaz de Usuario
- **Diseño Material 3** - Interfaz moderna y responsive
- **Gradientes personalizados** - Tema ResQ con colores deep orange
- **Validación de formularios** - Validación en tiempo real
- **Manejo de errores** - Mensajes de error claros y accesibles

### 🔐 Seguridad
- **Almacenamiento Seguro** - flutter_secure_storage para tokens
- **Validación de entrada** - Sanitización de datos
- **Encriptación** - Tokens almacenados de forma segura

## 📦 Dependencias Añadidas

```yaml
dependencies:
  http: ^1.1.0              # Peticiones HTTP
  provider: ^6.0.0          # State management
  flutter_secure_storage: ^9.0.0  # Almacenamiento seguro
  jwt_decoder: ^2.0.1       # Decodificación de JWT
  url_launcher: ^6.1.0      # Abrir links
  connectivity_plus: ^5.0.0  # Detectar conectividad
```

## 📂 Estructura del Proyecto

```
lib/
├── main.dart                      # Punto de entrada
├── providers/
│   └── auth_provider.dart        # Estado de autenticación
├── screens/
│   ├── splash_screen.dart        # Pantalla de inicio
│   ├── login_screen.dart         # Login y Register
│   └── dashboard_screen.dart     # Dashboard principal
├── services/
│   └── api_service.dart          # Servicios API
├── models/
│   └── user.dart                 # Modelo de usuario
├── widgets/
│   └── (componentes reutilizables)
└── utils/
    └── (funciones auxiliares)
```

## 🚀 Uso

### Instalación

1. **Clonar repositorio**
```bash
git clone <repo>
cd resq_operador_ambulancia
```

2. **Instalar dependencias**
```bash
flutter pub get
```

3. **Ejecutar aplicación**
```bash
flutter run
```

### Configuración

Actualizar la URL base en `lib/services/api_service.dart`:
```dart
static const String baseUrl = 'http://localhost:8000/api';
```

## 🔑 Funcionalidades

### Login Screen
- Formulario de login con validación
- Mostrar/ocultar contraseña
- Enlace a pantalla de registro
- Manejo de errores

### Register Screen
- Registro con campos: nombre, email, teléfono, placa
- Validación de contraseñas coincidentes
- Términos y condiciones
- Validación de email
- Contraseña mínimo 6 caracteres

### Dashboard
- Bienvenida personalizada
- Información de perfil
- Estado del operador
- Acciones rápidas (placeholder)
- Opción de logout

## 🔄 Flujo de Autenticación

```
Splash Screen
    ↓
¿Hay sesión? 
    ├─ Sí → Dashboard
    └─ No → Login
         ├─ Login → Dashboard
         └─ Register → Dashboard
```

## 🛠️ Desarrollo Futuro

- [ ] Mapa de ubicación en tiempo real
- [ ] Chat con solicitantes
- [ ] Sistema de órdenes de despacho
- [ ] Historial de viajes
- [ ] Perfil y configuración
- [ ] Notificaciones push
- [ ] Modo offline
- [ ] Analytics

## 📝 Notas

- Usar `flutter pub get` después de cambios en pubspec.yaml
- Para testing: `flutter test`
- Para build production: `flutter build apk` (Android) o `flutter build ios` (iOS)

## 📄 Licencia

Privada - ResQ 2025
