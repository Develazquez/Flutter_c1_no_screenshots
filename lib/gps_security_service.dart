import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

/// Widget que protege la aplicación bloqueando la pantalla si se detecta Fake GPS.
/// Utiliza un stream de posición para monitorear en tiempo real.
/// Se cierra automáticamente cuando el usuario desactiva la ubicación falsa.
class FakeGpsGuard extends StatefulWidget {
  final Widget child;

  const FakeGpsGuard({super.key, required this.child});

  @override
  State<FakeGpsGuard> createState() => _FakeGpsGuardState();
}

class _FakeGpsGuardState extends State<FakeGpsGuard> with WidgetsBindingObserver {
  /// Estado actual: ¿se detectó ubicación simulada?
  bool _isMocked = false;

  /// Suscripción al stream de posiciones en tiempo real
  StreamSubscription<Position>? _positionSubscription;

  /// Timer de respaldo para reintentar si el stream falla
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    // Observar cambios del ciclo de vida (cuando la app vuelve del background)
    WidgetsBinding.instance.addObserver(this);
    // Iniciar la verificación de seguridad
    _initializeGpsMonitoring();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Cuando la app vuelve al primer plano, reiniciar el monitoreo
    // Esto cubre el caso donde el usuario activa/desactiva Fake GPS
    // mientras la app está en segundo plano
    if (state == AppLifecycleState.resumed) {
      _stopMonitoring();
      _initializeGpsMonitoring();
    }
  }

  /// Solicita permisos e inicia el monitoreo de ubicación
  Future<void> _initializeGpsMonitoring() async {
    try {
      // 1. Verificar si el GPS está encendido
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        // Si el GPS está apagado, reintentar en 5 segundos
        _scheduleRetry();
        return;
      }

      // 2. Verificar y solicitar permisos
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _scheduleRetry();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _scheduleRetry();
        return;
      }

      // 3. Hacer una verificación inmediata antes de iniciar el stream
      await _checkPositionOnce();

      // 4. Iniciar el stream de posiciones en tiempo real
      _startPositionStream();
    } catch (e) {
      debugPrint('[FakeGpsGuard] Error al inicializar: $e');
      _scheduleRetry();
    }
  }

  /// Obtiene la posición una sola vez para verificación inmediata
  Future<void> _checkPositionOnce() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _updateMockStatus(position.isMocked);
    } catch (e) {
      debugPrint('[FakeGpsGuard] Error en verificación inicial: $e');
    }
  }

  /// Inicia un stream continuo de posiciones para detectar cambios en tiempo real
  void _startPositionStream() {
    _positionSubscription?.cancel();
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0, // Notificar en cada actualización de posición
      ),
    ).listen(
      (Position position) {
        _updateMockStatus(position.isMocked);
      },
      onError: (error) {
        debugPrint('[FakeGpsGuard] Error en stream: $error');
        _scheduleRetry();
      },
    );
  }

  /// Actualiza el estado de mock solo si cambió
  void _updateMockStatus(bool isMocked) {
    if (_isMocked != isMocked && mounted) {
      setState(() {
        _isMocked = isMocked;
      });
      if (isMocked) {
        debugPrint('[FakeGpsGuard] ⚠️ UBICACIÓN SIMULADA DETECTADA');
      } else {
        debugPrint('[FakeGpsGuard] ✅ Ubicación real confirmada');
      }
    }
  }

  /// Programa un reintento si algo falla (GPS apagado, sin permisos, etc.)
  void _scheduleRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        _initializeGpsMonitoring();
      }
    });
  }

  /// Detiene el monitoreo y cancela timers
  void _stopMonitoring() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopMonitoring();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        // La aplicación normal subyacente
        widget.child,

        // Capa de bloqueo persistente cuando se detecta Fake GPS
        if (_isMocked)
          Positioned.fill(
            child: AbsorbPointer(
              // AbsorbPointer impide que CUALQUIER toque llegue a la app debajo
              absorbing: true,
              child: Container(
                color: const Color(0xEE000000), // Fondo casi completamente opaco
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Center(
                    child: Material(
                      color: Colors.transparent,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1C2230),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.redAccent,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.redAccent.withValues(alpha: 0.3),
                              blurRadius: 30,
                              spreadRadius: 8,
                            ),
                          ],
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.gps_off_rounded,
                              color: Colors.redAccent,
                              size: 72,
                            ),
                            SizedBox(height: 20),
                            Text(
                              '⛔ Acceso Bloqueado',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                decoration: TextDecoration.none,
                              ),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Se ha detectado el uso de ubicaciones simuladas (Fake GPS).\n\n'
                              'Por motivos de seguridad, la aplicación permanecerá bloqueada '
                              'hasta que desactives la ubicación falsa.\n\n'
                              'Esta pantalla se cerrará automáticamente cuando '
                              'se detecte una ubicación real.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                                height: 1.6,
                                decoration: TextDecoration.none,
                              ),
                            ),
                            SizedBox(height: 32),
                            SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                color: Colors.redAccent,
                                strokeWidth: 3,
                              ),
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Monitoreando ubicación...',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white38,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
