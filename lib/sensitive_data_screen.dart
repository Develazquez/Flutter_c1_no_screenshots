import 'package:flutter/material.dart';
import 'secure_storage_service.dart';

class SensitiveDataScreen extends StatefulWidget {
  const SensitiveDataScreen({super.key});

  @override
  State<SensitiveDataScreen> createState() => _SensitiveDataScreenState();
}

class _SensitiveDataScreenState extends State<SensitiveDataScreen> {
  final _passwordsController = TextEditingController();
  final _notesController = TextEditingController();
  final _phoneController = TextEditingController();
  final _creditCardController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await SecureStorageService.getSensitiveData();
    setState(() {
      _passwordsController.text = data['passwords'] ?? '';
      _notesController.text = data['notes'] ?? '';
      _phoneController.text = data['phone'] ?? '';
      _creditCardController.text = data['creditCard'] ?? '';
      _isLoading = false;
    });
  }

  Future<void> _saveData() async {
    setState(() => _isLoading = true);
    await SecureStorageService.saveSensitiveData(
      _passwordsController.text,
      _notesController.text,
      _phoneController.text,
      _creditCardController.text,
    );
    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Datos guardados de forma segura'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Captura de Datos Sensibles')),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Padding(
            padding: const EdgeInsets.all(24.0),
            child: ListView(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C2230),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF2A3244)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.security, color: Color(0xFFCBA135)),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Toda la información ingresada aquí será cifrada utilizando el hardware de seguridad del dispositivo.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF7A8A9E)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _passwordsController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contraseñas Guardadas',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.password),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _notesController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Notas Privadas',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Número de Teléfono',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.phone),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _creditCardController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Tarjeta de Crédito',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.credit_card),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _saveData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFCBA135), // gold
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      )
                    ),
                    child: const Text('GUARDAR DATOS ENCRIPTADOS', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
    );
  }
}
