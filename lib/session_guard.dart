import 'dart:async';
import 'package:flutter/material.dart';
import 'secure_storage_service.dart';

class SessionGuard extends StatefulWidget {
  final Widget child;
  final Duration inactivityDuration;
  final VoidCallback onSessionTimeout;

  const SessionGuard({
    super.key,
    required this.child,
    required this.inactivityDuration,
    required this.onSessionTimeout,
  });

  @override
  State<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<SessionGuard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(widget.inactivityDuration, _handleInactivity);
  }

  void _resetTimer() {
    _startTimer();
  }

  Future<void> _handleInactivity() async {
    // Almacenar token de sesión y marca de tiempo encriptados
    final timeoutTimestamp = DateTime.now().toIso8601String();
    await SecureStorageService.saveSessionData(
      'token_simulado_123456',
      timeoutTimestamp,
    );

    // Ejecutar callback para cerrar sesión y redirigir
    widget.onSessionTimeout();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetTimer(),
      onPointerMove: (_) => _resetTimer(),
      onPointerUp: (_) => _resetTimer(),
      // Envuelve toda la aplicación o el árbol de navegación
      child: widget.child,
    );
  }
}
