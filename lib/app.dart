import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'gps_security_service.dart';
import 'home_screen.dart';
import 'session_guard.dart';
import 'secure_storage_service.dart';
import 'sensitive_data_screen.dart';
import 'usb_debug_guard.dart';

// ─── Paleta de colores ───────────────────────────────────────────────────────
class _AppColors {
  static const Color background    = Color(0xFF0D1117);
  static const Color surface       = Color(0xFF161B22);
  static const Color surfaceCard   = Color(0xFF1C2230);
  static const Color border        = Color(0xFF2A3244);
  static const Color gold          = Color(0xFFCBA135);
  static const Color goldLight     = Color(0xFFE8C65A);
  static const Color textPrimary   = Color(0xFFEAEEF4);
  static const Color textSecondary = Color(0xFF7A8A9E);
  static const Color error         = Color(0xFFCF6679);
  static const Color inputFill     = Color(0xFF111620);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Acceso Seguro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: _AppColors.gold,
          surface: _AppColors.surface,
          error: _AppColors.error,
        ),
        useMaterial3: true,
      ),
      builder: (context, child) {
        final content = FakeGpsGuard(child: child ?? const SizedBox.shrink());
        return UsbDebugGuard(child: content);
      },
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => SessionGuard(
              inactivityDuration: const Duration(minutes: 10),
              onSessionTimeout: () {
                Navigator.of(context, rootNavigator: true)
                    .pushReplacementNamed('/login');
              },
              child: const HomeScreen(),
            ),
        '/sensitive_data': (context) => const SensitiveDataScreen(),
      },
    );
  }
}

// ─── Pantalla de Login ────────────────────────────────────────────────────────
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _userController     = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword     = true;
  bool _isLoading           = false;

  late final AnimationController _animCtrl;
  late final Animation<double>   _fadeAnim;
  late final Animation<Offset>   _slideAnim;

  final LocalAuthentication auth = LocalAuthentication();
  bool _canCheckBiometrics = false;
  bool _hasSavedBiometricKey = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    _animCtrl.forward();
  }

  Future<void> _checkBiometrics() async {
    final canCheck = await auth.canCheckBiometrics || await auth.isDeviceSupported();
    final hasKey = await SecureStorageService.hasBiometricKey();
    if (mounted) {
      setState(() {
        _canCheckBiometrics = canCheck;
        _hasSavedBiometricKey = hasKey;
      });
    }
  }

  Future<void> _handleBiometricLogin() async {
    try {
      final authenticated = await auth.authenticate(
        localizedReason: 'Inicia sesión con tu huella para acceder a los datos',
        persistAcrossBackgrounding: true,
        biometricOnly: true,
      );
      if (authenticated && mounted) {
        Navigator.of(context).pushReplacementNamed('/home');
      }
    } catch (e) {
      debugPrint('Error biométrico: $e');
    }
  }

  Future<void> _handleLogin() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 1500));
    
    await SecureStorageService.saveBiometricKey('generated_key_${DateTime.now().millisecondsSinceEpoch}');

    if (mounted) {
      setState(() => _isLoading = false);
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.background,
      body: Stack(
        children: [
          _BackgroundDecoration(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 28.0, vertical: 40.0),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(),
                        const SizedBox(height: 40),
                        _FormCard(
                          userController:     _userController,
                          passwordController: _passwordController,
                          obscurePassword:    _obscurePassword,
                          isLoading:          _isLoading,
                          canUseBiometrics:   _canCheckBiometrics && _hasSavedBiometricKey,
                          onTogglePassword: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                          onLogin: _handleLogin,
                          onBiometricLogin: _handleBiometricLogin,
                        ),
                        const SizedBox(height: 24),
                        _DemoCredentials(),
                        const SizedBox(height: 20),
                        _SecurityNote(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackgroundDecoration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -120,
          right: -80,
          child: Container(
            width: 320,
            height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  _AppColors.gold.withValues(alpha: 0.08),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -160,
          left: -60,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF1E3A5F).withValues(alpha: 0.35),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 2,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  _AppColors.gold,
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: _AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _AppColors.border, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _AppColors.gold.withValues(alpha: 0.15),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            Icons.shield_outlined,
            size: 36,
            color: _AppColors.gold,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'SISTEMA DE ACCESO',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 4.0,
            color: _AppColors.gold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        const Text(
          'Inicio de Sesión',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w300,
            letterSpacing: 0.5,
            color: _AppColors.textPrimary,
            height: 1.2,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 32, height: 1, color: _AppColors.border),
            const SizedBox(width: 10),
            Container(
              width: 6, height: 6,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: _AppColors.gold,
              ),
            ),
            const SizedBox(width: 10),
            Container(width: 32, height: 1, color: _AppColors.border),
          ],
        ),
      ],
    );
  }
}

class _FormCard extends StatelessWidget {
  final TextEditingController userController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool isLoading;
  final bool canUseBiometrics;
  final VoidCallback onTogglePassword;
  final VoidCallback onLogin;
  final VoidCallback onBiometricLogin;

  const _FormCard({
    required this.userController,
    required this.passwordController,
    required this.obscurePassword,
    required this.isLoading,
    required this.canUseBiometrics,
    required this.onTogglePassword,
    required this.onLogin,
    required this.onBiometricLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: _AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InputLabel(label: 'Usuario'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: userController,
            hint: 'usuario@empresa.com',
            prefixIcon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 20),
          _InputLabel(label: 'Contraseña'),
          const SizedBox(height: 8),
          _StyledTextField(
            controller: passwordController,
            hint: '••••••••••',
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: obscurePassword,
            suffixIcon: IconButton(
              icon: Icon(
                obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _AppColors.textSecondary,
                size: 20,
              ),
              onPressed: onTogglePassword,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '¿Olvidó su contraseña?',
              style: TextStyle(
                fontSize: 12,
                color: _AppColors.gold.withValues(alpha: 0.85),
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(height: 28),
          _LoginButton(isLoading: isLoading, onPressed: onLogin),
          if (canUseBiometrics) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: isLoading ? null : onBiometricLogin,
              icon: const Icon(Icons.fingerprint, size: 28),
              label: const Text('Iniciar con Huella', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _AppColors.surface,
                foregroundColor: _AppColors.gold,
                side: const BorderSide(color: _AppColors.gold, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InputLabel extends StatelessWidget {
  final String label;
  const _InputLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        letterSpacing: 2.0,
        color: _AppColors.textSecondary,
      ),
    );
  }
}

class _StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData prefixIcon;
  final bool obscureText;
  final Widget? suffixIcon;

  const _StyledTextField({
    required this.controller,
    required this.hint,
    required this.prefixIcon,
    this.obscureText = false,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      style: const TextStyle(
        color: _AppColors.textPrimary,
        fontSize: 14,
        letterSpacing: 0.3,
      ),
      cursorColor: _AppColors.gold,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: _AppColors.textSecondary,
          fontSize: 13,
        ),
        filled: true,
        fillColor: _AppColors.inputFill,
        prefixIcon: Icon(prefixIcon, color: _AppColors.textSecondary, size: 20),
        suffixIcon: suffixIcon,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _AppColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _AppColors.gold, width: 1.5),
        ),
      ),
    );
  }
}

class _LoginButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;

  const _LoginButton({required this.isLoading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 50,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isLoading
                ? [
                    _AppColors.gold.withValues(alpha: 0.4),
                    _AppColors.goldLight.withValues(alpha: 0.4),
                  ]
                : [
                    _AppColors.gold,
                    _AppColors.goldLight,
                  ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            if (!isLoading)
              BoxShadow(
                color: _AppColors.gold.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
          ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text(
                  'INICIAR SESIÓN',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.5,
                    color: Color(0xFF0D1117),
                  ),
                ),
        ),
      ),
    );
  }
}

class _DemoCredentials extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: _AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: _AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                'CREDENCIALES DE DEMOSTRACIÓN',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.0,
                  color: _AppColors.textSecondary.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _CredentialRow(label: 'Usuario', value: 'admin@demo.com'),
          const SizedBox(height: 6),
          _CredentialRow(label: 'Contraseña', value: 'super_secret_password'),
        ],
      ),
    );
  }
}

class _CredentialRow extends StatelessWidget {
  final String label;
  final String value;

  const _CredentialRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: _AppColors.textSecondary,
            ),
          ),
        ),
        const Text(
          '·',
          style: TextStyle(color: _AppColors.border, fontSize: 12),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            color: _AppColors.textPrimary,
            fontWeight: FontWeight.w500,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}

class _SecurityNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 12,
          color: _AppColors.textSecondary.withValues(alpha: 0.5),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Capturas de pantalla bloqueadas a nivel de SO (Android)',
            style: TextStyle(
              fontSize: 11,
              color: _AppColors.textSecondary.withValues(alpha: 0.5),
              letterSpacing: 0.2,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
