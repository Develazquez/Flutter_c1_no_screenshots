import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Guard RASP que bloquea la aplicación si se detecta depuración USB activa.
///
/// Utiliza un MethodChannel nativo para consultar directamente
/// [Settings.Global.ADB_ENABLED] de Android, lo cual es mucho más confiable
/// que paquetes de terceros como safe_device.
///
/// También re-verifica cada vez que la app regresa del background
/// (mediante [WidgetsBindingObserver]).
class UsbDebugGuard extends StatefulWidget {
  final Widget child;

  const UsbDebugGuard({super.key, required this.child});

  @override
  State<UsbDebugGuard> createState() => _UsbDebugGuardState();
}

class _UsbDebugGuardState extends State<UsbDebugGuard>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.example.c1_practica/security');

  bool _isBlocked = false;
  String _threatDescription = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkSecurity();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Re-verifica cuando la app vuelve al primer plano.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkSecurity();
    }
  }

  Future<void> _checkSecurity() async {
    // En modo debug de desarrollo permitimos ejecutar sin bloqueo.
    if (kDebugMode) return;

    try {
      final bool isUsbDebug =
          await _channel.invokeMethod<bool>('isUsbDebuggingEnabled') ?? false;
      final bool isDevOptions =
          await _channel.invokeMethod<bool>('isDeveloperOptionsEnabled') ??
              false;

      if (!mounted) return;

      if (isUsbDebug || isDevOptions) {
        final List<String> threats = [];
        if (isUsbDebug) threats.add('Depuración USB (ADB)');
        if (isDevOptions) threats.add('Opciones de Desarrollador');

        setState(() {
          _isBlocked = true;
          _threatDescription = threats.join(' y ');
        });
      } else {
        // Si antes estaba bloqueado y el usuario desactivó las opciones,
        // permitimos continuar.
        if (_isBlocked) {
          setState(() {
            _isBlocked = false;
            _threatDescription = '';
          });
        }
      }
    } on PlatformException catch (e) {
      debugPrint('Error al verificar seguridad del dispositivo: $e');
    } on MissingPluginException catch (e) {
      debugPrint('MethodChannel no disponible (¿ejecutando en web?): $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isBlocked) {
      return _BlockingScreen(threatDescription: _threatDescription);
    }
    return widget.child;
  }
}

/// Pantalla de bloqueo completa que reemplaza toda la UI cuando se detecta
/// un entorno inseguro. No es un diálogo — es una pantalla opaca que impide
/// cualquier interacción con la app.
class _BlockingScreen extends StatelessWidget {
  final String threatDescription;

  const _BlockingScreen({required this.threatDescription});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF0D1117),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icono animado de advertencia
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFCF6679).withValues(alpha: 0.12),
                      border: Border.all(
                        color: const Color(0xFFCF6679).withValues(alpha: 0.4),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      size: 48,
                      color: Color(0xFFCF6679),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Título
                  const Text(
                    'ENTORNO NO SEGURO',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3.0,
                      color: Color(0xFFCF6679),
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 16),

                  // Línea decorativa
                  Container(
                    width: 48,
                    height: 2,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFCF6679),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Detalle de la amenaza detectada
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C2230),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF2A3244),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFE8C65A),
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Amenaza detectada',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFE8C65A),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Se ha detectado que $threatDescription está activo(a) en este dispositivo.',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFFEAEEF4),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Por políticas de seguridad RASP, esta aplicación no puede ejecutarse en un entorno con herramientas de depuración habilitadas.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF7A8A9E),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Instrucciones
                  const Text(
                    'Desactiva las Opciones de Desarrollador y la Depuración USB en los Ajustes de tu dispositivo para continuar.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF7A8A9E),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 32),

                  // Botón para cerrar la app
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        SystemNavigator.pop();
                      },
                      icon: const Icon(Icons.exit_to_app),
                      label: const Text(
                        'CERRAR APLICACIÓN',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFCF6679),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
