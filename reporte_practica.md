# Reporte de Práctica: Prevención de Fuga de Información en Dispositivos Móviles

## 1. Materiales y Entorno
- **Sistema Operativo:** Windows.
- **Entorno de Desarrollo:** Android Studio / Visual Studio Code.
- **Framework:** Flutter (Dart).
- **Dispositivo de Pruebas:** Emulador de Android o dispositivo físico.
- **Dependencias y Librerías:** 
  - `geolocator: ^13.0.2` (para el manejo y detección de la ubicación).
  - `flutter_secure_storage` (para el almacenamiento encriptado de datos sensibles).
  - `firebase_core` y `firebase_messaging` (para la recepción de notificaciones Push y borrado remoto).
- **Lenguajes:** Dart (Flutter) y Kotlin (Android nativo).

## 2. Introducción
En la actualidad, las aplicaciones móviles manejan datos altamente confidenciales, convirtiéndolas en objetivos principales para la fuga y el robo de información. Las amenazas a la seguridad no solo provienen de vectores digitales (como la toma no autorizada de capturas de pantalla o la falsificación de coordenadas GPS para cometer fraudes), sino también de riesgos físicos directos, como el extravío o robo del dispositivo, accesos indebidos a sesiones desatendidas, y la manipulación en tiempo de ejecución del dispositivo mediante herramientas de desarrollo o depuración activa (depuración USB). Ante este panorama, resulta imperativo diseñar una estrategia de defensa profunda: no solo se deben mitigar riesgos con un módulo RASP (Runtime Application Self-Protection) para bloquear la app ante entornos inseguros de depuración, sino también restringir capturas de pantalla, encriptar datos sensibles en el hardware y mantener la capacidad de destruir la información de forma remota en caso de emergencia.

El objetivo de esta práctica es implementar controles de seguridad en una aplicación móvil híbrida desarrollada con Flutter. Las medidas implementadas buscan:
1. Bloquear capturas y grabaciones de pantalla a nivel del sistema operativo.
2. Detectar y restringir el uso de aplicaciones que simulan la ubicación (Fake GPS).
3. Gestionar sesiones mediante un temporizador de inactividad y proteger credenciales usando almacenamiento encriptado.
4. Proveer un baúl de datos encriptados para que el usuario almacene información altamente confidencial (ej. contraseñas, notas, tarjetas).
5. Implementar un protocolo de "Borrado Remoto" de emergencia utilizando notificaciones push (FCM) para destruir la información encriptada en caso de robo o pérdida del dispositivo.
6. Integrar un módulo RASP (Autoprotección de Aplicaciones en Tiempo de Ejecución) para detectar y bloquear el acceso a la app si el dispositivo tiene habilitadas las herramientas de desarrollo o la depuración USB.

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

### D. Baúl de Datos Encriptados
Para garantizar que la información ingresada por el usuario no pueda ser extraída mediante análisis forense del dispositivo o dispositivos rooteados, se implementó un baúl de datos cifrados.
1. Se extendió el uso del `SecureStorageService` para alojar distintos campos de información sensible como "Contraseñas Guardadas", "Notas Privadas", "Número de Teléfono" y "Tarjeta de Crédito".
2. Cada uno de estos campos es guardado individualmente utilizando su propia llave criptográfica en el hardware de seguridad del dispositivo.
3. Se diseñó la interfaz gráfica `SensitiveDataScreen` para capturar estos datos de forma intuitiva, con teclados adaptados y campos ofuscados (contraseñas).

### E. Borrado Remoto mediante Firebase Cloud Messaging (FCM)
Como última línea de defensa ante la pérdida o robo del dispositivo físico, se configuró la capacidad de eliminar remotamente el baúl de datos encriptados.
1. Se instalaron las dependencias de Firebase y se configuró el proyecto con `flutterfire_cli` para enlazar la aplicación a un proyecto en la consola de Firebase.
2. En el archivo `firebase_messaging_service.dart`, se obtienen los permisos de notificación y el token único (FCM Token) del dispositivo.
3. Se establecieron `listeners` en la aplicación (tanto para primer plano como para segundo plano) para interceptar los mensajes de datos entrantes.
4. **Flujo de Borrado (Remote Wipe):** Cuando un administrador envía una notificación de Firebase estructurada con el dato personalizado `action: 'remote_wipe'`, el servicio intercepta el mensaje e invoca silenciosamente el método `SecureStorageService.clearSessionData()`. Esto purga instantánea y definitivamente todo el baúl de datos cifrados almacenados en el dispositivo.

### F. Módulo RASP: Prevención contra Depuración USB y Opciones de Desarrollador
Para prevenir que un actor malicioso analice la memoria de la aplicación o modifique su comportamiento en tiempo de ejecución (ej. mediante ADB u otras herramientas de depuración), se integró una capa de autoprotección RASP.
1. Se estableció un canal de comunicación nativo (`MethodChannel`) en `MainActivity.kt` (`com.example.c1_practica/security`) con métodos para consultar las propiedades `ADB_ENABLED` y `DEVELOPMENT_SETTINGS_ENABLED` directamente de los ajustes de Android (`Settings.Global`).
2. Se desarrolló el widget `UsbDebugGuard` en Flutter (`lib/usb_debug_guard.dart`), el cual actúa como una barrera superior en la jerarquía visual de la aplicación.
3. **Flujo de Seguridad RASP:** 
   - Durante la inicialización y cada vez que la app regresa del modo segundo plano (capturado gracias al mixin `WidgetsBindingObserver`), se invoca asíncronamente el canal nativo.
   - Si se determina que la depuración o las opciones de desarrollo están activas y el software no está siendo compilado explícitamente en modo Debug (validado mediante `kDebugMode`), se bloquea el acceso.
   - En lugar de usar simples alertas, el `UsbDebugGuard` renderiza de inmediato una pantalla opaca ("ENTORNO NO SEGURO") que oculta todo el contenido y deshabilita cualquier interacción táctil con los módulos subyacentes, forzando al usuario a cerrar la aplicación hasta mitigar la amenaza de entorno.

## 4. Conclusión
La seguridad en aplicaciones móviles requiere un enfoque en múltiples capas. Mediante esta práctica se demostró cómo combinar soluciones a nivel de framework (Flutter) y a nivel nativo (Android) para prevenir vulnerabilidades comunes. 

El uso de `FLAG_SECURE` es un método altamente efectivo para salvaguardar la privacidad visual de los datos frente a malware o usuarios finales curiosos. Por otra parte, la validación constante del origen de las coordenadas del GPS asegura que la información de geolocalización consumida por la app sea auténtica, previniendo fraudes y manteniendo la integridad del sistema. Adicionalmente, el cierre automático de sesiones, el baúl de datos cifrados respaldado por hardware, y la capacidad de ejecutar un Borrado Remoto a través de Firebase, crean un ecosistema resistente a accesos físicos no autorizados en dispositivos robados o extraviados. Finalmente, la integración RASP con detección nativa de depuración USB sella la superficie de ataque frente a intentos de inyección de código y análisis dinámico de la memoria. Estas configuraciones resultan en conjunto un estándar esencial para el desarrollo de aplicaciones empresariales o financieras donde la confiabilidad y la protección de los datos son sumamente críticas.
