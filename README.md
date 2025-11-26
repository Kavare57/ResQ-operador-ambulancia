# ResQ - Operador de Ambulancia 🚑

Aplicación móvil Flutter para operadores de ambulancia del sistema ResQ. Permite recibir órdenes de despacho en tiempo real, visualizar rutas óptimas y realizar seguimiento de emergencias.

## 🎯 Características Principales

### Autenticación
- Login con email y contraseña
- Opción "Recordarme" para sesión persistente
- Logout seguro
- Validación de tokens JWT

### Dashboard en Tiempo Real
- Mapa interactivo con ubicación actual de la ambulancia
- Tracking GPS automático cada 5 segundos
- Visualización de ubicación del paciente
- Ruta óptima calculada por calles usando OSRM
- Polyline visual de la ruta en el mapa
- Información de distancia y tiempo estimado

### Órdenes de Despacho
- Recepción de órdenes vía WebSocket en tiempo real
- Notificación emergente con información del paciente
- Detalles de la emergencia:
  - Nivel de prioridad (ALTA/MEDIA/BAJA)
  - Datos del paciente
  - Ubicación exacta con coordenadas
  - Descripción de la emergencia
- Botón "Entendido" para cerrar notificación

### Perfil del Operador
- Información personal del operador
- Datos de la ambulancia asignada
- Placa y tipo de ambulancia
- Estado de disponibilidad

## 🛠️ Tecnologías

- **Flutter 3.10+** - Framework multiplataforma
- **Provider** - Gestión de estado
- **flutter_map** - Visualización de mapas OpenStreetMap
- **Geolocator** - Servicios de geolocalización
- **flutter_polyline_points** - Decodificación de polylines
- **web_socket_channel** - Comunicación WebSocket
- **flutter_secure_storage** - Almacenamiento seguro
- **jwt_decoder** - Decodificación de tokens JWT

## 📁 Estructura del Proyecto

```
lib/
├── main.dart                      # Punto de entrada
├── models/                        # Modelos de datos
│   ├── ambulancia.dart
│   ├── orden_despacho.dart
│   └── user.dart
├── providers/                     # Gestión de estado
│   └── auth_provider.dart
├── screens/                       # Pantallas de la app
│   ├── splash_screen.dart
│   ├── login_screen.dart
│   ├── dashboard_screen.dart
│   └── profile_screen.dart
└── services/                      # Servicios
    ├── api_service.dart           # Llamadas HTTP al backend
    ├── location_service.dart      # Servicios GPS
    ├── routing_service.dart       # Cálculo de rutas OSRM/Google Maps
    └── websocket_service.dart     # Conexión WebSocket
```

## 🚀 Instalación

### Requisitos Previos
- Flutter SDK 3.10 o superior
- Dart SDK
- Android Studio / Xcode (para desarrollo móvil)
- Backend ResQ corriendo en el servidor

### Pasos de Instalación

1. Clonar el repositorio:
```bash
git clone https://github.com/Kavare57/ResQ-operador-ambulancia.git
cd ResQ-operador-ambulancia
```

2. Instalar dependencias:
```bash
flutter pub get
```

3. Configurar la URL del backend en `lib/services/api_service.dart`:
```dart
static const String baseUrl = 'http://TU_IP_BACKEND:8000';
```

4. Ejecutar la aplicación:
```bash
flutter run
```

## 🔧 Configuración

### Permisos Android
La app requiere los siguientes permisos en `android/app/src/main/AndroidManifest.xml`:
- `ACCESS_FINE_LOCATION` - GPS de alta precisión
- `ACCESS_COARSE_LOCATION` - GPS aproximado
- `INTERNET` - Conexión a internet

### Permisos iOS
Configurar en `ios/Runner/Info.plist`:
- `NSLocationWhenInUseUsageDescription`
- `NSLocationAlwaysUsageDescription`

## 📡 Integración con Backend

### WebSocket
Conecta a: `ws://BACKEND_IP:8000/ws/ambulancias/{id_ambulancia}`

Envía ubicación cada 5 segundos:
```json
{
  "tipo": "ubicacion",
  "ambulancia_id": 1,
  "latitud": 4.7110,
  "longitud": -74.0721
}
```

Recibe órdenes de despacho:
```json
{
  "tipo": "orden_despacho",
  "id": 123,
  "solicitud_id": 456,
  "descripcion": "Descripción de la emergencia",
  "nivelPrioridad": "ALTA",
  "solicitante": {...},
  "ubicacion": {...}
}
```

### API REST
- **POST** `/auth/login` - Iniciar sesión
- **GET** `/operador-ambulancia/me` - Obtener perfil
- **PUT** `/operador-ambulancia/disponibilidad/{id}` - Actualizar disponibilidad

## 🗺️ Sistema de Rutas

La app utiliza **OSRM (Open Source Routing Machine)** para calcular rutas óptimas:
- Rutas por calles reales (no líneas rectas)
- Cálculo de distancia y tiempo estimado
- Visualización con polylines en el mapa
- Fallback a línea recta si el servicio falla

Alternativa: Google Directions API (requiere API Key)

## 🔐 Seguridad

- Tokens JWT almacenados en `flutter_secure_storage`
- Credenciales encriptadas
- Sesión persistente con refresh automático
- Validación de tokens en cada request

## 👥 Equipo de Desarrollo

Sistema ResQ - Gestión de Emergencias Médicas
- Frontend Ambulancia: Flutter
- Backend: Python FastAPI
- Otros componentes: Frontend Solicitantes, Operador Emergencia

## 📄 Licencia

Proyecto privado - ResQ System

## 📞 Soporte

Para problemas o consultas sobre el sistema ResQ, contactar al equipo de desarrollo.
