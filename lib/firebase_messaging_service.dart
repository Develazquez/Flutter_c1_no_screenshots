import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'secure_storage_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('[FCM] Mensaje recibido en background: ${message.messageId}');
  await _handleRemoteMessage(message);
}

Future<void> _handleRemoteMessage(RemoteMessage message) async {
  final data = message.data;
  
  if (data['action'] == 'remote_wipe') {
    debugPrint('[FCM] ⚠️ Alerta de Borrado Remoto Recibida. Ejecutando Wipe...');
    await SecureStorageService.clearSessionData();
    debugPrint('[FCM] ✅ Wipe remoto ejecutado con éxito.');
  }
}

class FirebaseMessagingService {
  static Future<void> init() async {
    try {
      final messaging = FirebaseMessaging.instance;

      NotificationSettings settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint('[FCM] Permisos de notificación: ${settings.authorizationStatus}');

      
      String? token = await messaging.getToken();
      debugPrint('====================================');
      debugPrint('[FCM] Token de dispositivo para pruebas: $token');
      debugPrint('====================================');

      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        debugPrint('[FCM] Mensaje recibido en foreground: ${message.messageId}');
        await _handleRemoteMessage(message);
      });

      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    } catch (e) {
      debugPrint('[FCM] Error inicializando Firebase Messaging: $e');
    }
  }
}
