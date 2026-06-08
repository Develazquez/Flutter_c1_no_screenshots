# Reporte de Práctica: Prevención de Fuga de Información en Dispositivos Móviles

## 1. Materiales y Entorno
- **Sistema Operativo:** Windows.
- **Entorno de Desarrollo:** Android Studio / Visual Studio Code.
- **Framework:** Flutter (Dart).
- **Dispositivo de Pruebas:** Emulador de Android o dispositivo físico.
- **Dependencias y Librerías:** 
  - `geolocator: ^13.0.2` (para el manejo y detección de la ubicación).
  - `flutter_secure_storage` (para el almacenamiento encriptado de datos sensibles).
- **Lenguajes:** Dart (Flutter) y Kotlin (Android nativo).

## 2. Introducción
En la actualidad, las aplicaciones móviles manejan datos altamente sensibles, lo que las convierte en objetivos potenciales para la fuga y el robo de información. Entre los riesgos de seguridad y privacidad más críticos se encuentran la toma no autorizada de capturas de pantalla (que compromete datos confidenciales en pantalla), la simulación de ubicaciones GPS (que permite burlar restricciones geográficas) y el acceso no autorizado mediante sesiones desatendidas o el robo de credenciales en texto plano.

El objetivo de esta práctica es implementar controles de seguridad en una aplicación móvil híbrida desarrollada con Flutter. Las medidas implementadas buscan:
1. Bloquear capturas y grabaciones de pantalla a nivel del sistema operativo.
2. Detectar y restringir el uso de aplicaciones que simulan la ubicación (Fake GPS).
3. Gestionar sesiones mediante un temporizador de inactividad y proteger credenciales (tokens) usando almacenamiento encriptado.

## 3. Procedimiento

### A. Prevención de Capturas de Pantalla (Android)
Para evitar que el usuario o el sistema tomen capturas de pantalla o graben la aplicación, se utilizó una característica nativa de Android.
1. Se navegó al archivo nativo de Android: `android/app/src/main/kotlin/com/example/c1_practica_movil_fuga_informacion/MainActivity.kt`.
2. Dentro del método `onCreate`, se añadió la bandera de seguridad `FLAG_SECURE` a la ventana de la actividad.
   ```kotlin
   override fun onCreate(savedInstanceState: Bundle?) {
       super.onCreate(savedInstanceState)
       window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
   }
   ```
   *Esta instrucción indica a Android que el contenido es seguro y no debe ser capturado por el sistema ni mostrado en la previsualización de aplicaciones recientes.*

### B. Detección y Bloqueo de Fake GPS (Flutter)
Para proteger la integridad de los datos de ubicación, se desarrolló un servicio en Flutter.
1. Se agregó la dependencia `geolocator` en el archivo `pubspec.yaml` para acceder a la API de ubicación.
2. Se implementó el widget `FakeGpsGuard` en `lib/gps_security_service.dart`.
3. **Flujo de Seguridad:**
   - El servicio verifica continuamente que los servicios de ubicación estén activos y se tengan los permisos necesarios.
   - Utilizando `Geolocator.getPositionStream`, se mantiene una escucha en tiempo real de las actualizaciones de ubicación del dispositivo.
   - En cada lectura, se inspecciona la propiedad `isMocked` del objeto `Position`.
   - Si `isMocked == true`, significa que la ubicación proviene de una app de "Fake GPS". En este caso, la aplicación levanta una pantalla roja de alerta y bloquea completamente las interacciones del usuario (`AbsorbPointer`).
   - El sistema se mantiene bloqueado hasta que se recibe una nueva coordenada y se comprueba que `isMocked == false` (ubicación real confirmada).

### C. Control de Inactividad y Almacenamiento Seguro
Para prevenir accesos no autorizados en sesiones desatendidas, se implementó un control de inactividad que cierra automáticamente la sesión.
1. Se añadió la dependencia `flutter_secure_storage` en el archivo `pubspec.yaml`.
2. Se desarrolló el servicio `SecureStorageService` en `lib/secure_storage_service.dart`, que provee una interfaz para guardar y eliminar datos de manera encriptada utilizando los mecanismos nativos del dispositivo (Keystore en Android y Keychain en iOS).
3. Se creó el widget `SessionGuard` en `lib/session_guard.dart`, el cual envuelve la interfaz de usuario con un `Listener` de Flutter para capturar cualquier interacción táctil (`onPointerDown`, `onPointerMove`, `onPointerUp`).
4. **Flujo de Seguridad:**
   - Un `Timer` interno inicia el conteo al arrancar la sesión del usuario.
   - Cada interacción en la pantalla reinicia el `Timer`, confirmando que el usuario sigue activo.
   - Si se supera el límite de tiempo de inactividad establecido, se guarda el token de la sesión junto con una marca de tiempo (timestamp) en el almacenamiento seguro (`SecureStorageService`).
   - Tras resguardar la información, se cierra la sesión y se redirige automáticamente al usuario a la pantalla de inicio de sesión de forma segura.

## 4. Conclusión
La seguridad en aplicaciones móviles requiere un enfoque en múltiples capas. Mediante esta práctica se demostró cómo combinar soluciones a nivel de framework (Flutter) y a nivel nativo (Android) para prevenir vulnerabilidades comunes. 

El uso de `FLAG_SECURE` es un método altamente efectivo para salvaguardar la privacidad visual de los datos frente a malware o usuarios finales curiosos. Por otra parte, la validación constante del origen de las coordenadas del GPS asegura que la información de geolocalización consumida por la app sea auténtica, previniendo fraudes y manteniendo la integridad del sistema. Adicionalmente, el cierre automático de sesiones por inactividad y el uso de almacenamiento encriptado protegen contra accesos no autorizados en dispositivos físicos comprometidos o descuidados. Estas configuraciones resultan en conjunto un estándar esencial para el desarrollo de aplicaciones empresariales o financieras donde la confiabilidad y la protección de los datos son sumamente críticas.
