import 'package:flutter_test/flutter_test.dart';
import 'package:c1_practica_movil_fuga_informacion/app.dart';

void main() {
  testWidgets('Login screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the login screen title exists.
    expect(find.text('SISTEMA DE ACCESO'), findsOneWidget);
    expect(find.text('Inicio de Sesión'), findsOneWidget);

    // Verify that the login button exists.
    expect(find.text('INICIAR SESIÓN'), findsOneWidget);
    
    // Verify that the demo credentials block exists.
    expect(find.text('CREDENCIALES DE DEMOSTRACIÓN'), findsOneWidget);
    expect(find.text('admin@demo.com'), findsOneWidget);
  });
}
