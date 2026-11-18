import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signi_app/main.dart';

void main() {
  testWidgets('Login screen returns to welcome screen', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Volver atrás'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(400, 640));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(800, 1000));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Volver atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Registrarse'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('Registration screen returns to welcome screen', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Registrarse'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Volver atrás'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(400, 640));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(800, 1000));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Volver atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });
}
