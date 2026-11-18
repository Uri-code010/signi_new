import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:signi_app/main.dart';
import 'package:signi_app/progress.dart';

Future<void> iniciar(WidgetTester tester, [Map<String, Object> valores = const {}]) async {
  SharedPreferences.setMockInitialValues(valores);
  progreso = await ProgressStore.cargar();
  await tester.binding.setSurfaceSize(const Size(800, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const MyApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Login vuelve a la bienvenida', (tester) async {
    await iniciar(tester);
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Volver atrás'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Registrarse'), findsOneWidget);
  });

  testWidgets('Registro vuelve a la bienvenida', (tester) async {
    await iniciar(tester);
    await tester.tap(find.text('Registrarse'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Volver atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });

  testWidgets('Sesión guardada abre el mapa y las lecciones bloqueadas avisan', (tester) async {
    await iniciar(tester, {'correo': 'ana@correo.com'});
    expect(find.textContaining('Hola, ana'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsNWidgets(4));

    await tester.tap(find.text('Alfabeto'));
    await tester.pump();
    expect(find.textContaining('Completa la lección anterior'), findsOneWidget);
  });

  testWidgets('Lección completa: tarjetas, ejercicios y progreso guardado', (tester) async {
    await iniciar(tester, {'correo': 'ana@correo.com'});
    await tester.tap(find.text('Saludos'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Ir a los ejercicios'));
    await tester.pumpAndSettle();

    for (var q = 0; q < 5; q++) {
      expect(find.text('Pregunta ${q + 1} de 5'), findsOneWidget);
      // Las opciones son ListTile; probamos una cualquiera.
      await tester.tap(find.byType(ListTile).first);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    expect(find.text('¡Lección completada!'), findsOneWidget);
    expect(progreso.completada(0), isTrue);
    expect(progreso.desbloqueada(1), isTrue);

    await tester.tap(find.text('Volver al mapa'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock), findsNWidgets(3));

    final recargado = await ProgressStore.cargar();
    expect(recargado.completada(0), isTrue);
  });

  testWidgets('Memorama: voltear cartas incrementa intentos', (tester) async {
    await iniciar(tester, {'correo': 'ana@correo.com'});
    await tester.tap(find.text('Memorama'));
    await tester.pumpAndSettle();
    expect(find.text('Intentos: 0   •   Mejor: -'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('carta-0')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('carta-1')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Intentos: 1'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Cerrar sesión regresa a la bienvenida', (tester) async {
    await iniciar(tester, {'correo': 'ana@correo.com'});
    await tester.tap(find.text('Progreso'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Registrarse'), findsOneWidget);
    expect(progreso.correo, isNull);
  });
}
