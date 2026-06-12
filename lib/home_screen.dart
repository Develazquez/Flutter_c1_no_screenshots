import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inicio'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              // Cierre de sesión manual
              Navigator.of(context).pushReplacementNamed('/login');
            },
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.shield_rounded,
              size: 80,
              color: Color(0xFFCBA135), 
            ),
            const SizedBox(height: 24),
            const Text(
              'Bienvenido al Sistema Seguro',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Estás autenticado.',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 40),
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.symmetric(horizontal: 32),
              decoration: BoxDecoration(
                color: const Color(0xFF1C2230),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2A3244)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Color(0xFF7A8A9E), size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Si dejas la aplicación inactiva por un tiempo, se cerrará tu sesión automáticamente.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF7A8A9E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              icon: const Icon(Icons.security),
              label: const Text('Administrar Datos Sensibles'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFCBA135),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: () {
                Navigator.of(context).pushNamed('/sensitive_data');
              },
            ),
          ],
        ),
      ),
    );
  }
}
