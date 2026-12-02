import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:signi_app/api.dart';
import 'package:signi_app/content.dart';
import 'package:signi_app/main.dart';
import 'package:signi_app/progress.dart';

Future<void> iniciar(
  WidgetTester tester, [
  Map<String, Object> valores = const {},
]) async {
  SharedPreferences.setMockInitialValues(valores);
  progreso = await ProgressStore.cargar();
  final contenido = [
    for (final l in lecciones)
      {
        'id': l.id,
        'titulo': l.titulo,
        'intro': l.intro,
        if (l.id == 1) ...{
          'recurso': 'https://www.youtube.com/watch?v=bNHYSmLu19E',
          'practica': 'Elige dos saludos del video y practícalos.',
        },
        'vocab': [
          for (final v in l.vocab)
            {
              'palabra': v.palabra,
              if (v.palabra == 'Hola') 'sena': 'https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Saludos/Hola_1.webp',
            },
        ],
      },
  ];
  final guardadas = <int, int>{};
  var memorama = 0;
  api = SigniApi(
    client: MockClient((request) async {
      dynamic respuesta;
      switch ('${request.method} ${request.url.path}') {
        case 'POST /api/login':
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['contrasena'] == 'incorrecta') {
            return http.Response(
              jsonEncode({'error': 'Credenciales incorrectas'}),
              401,
            );
          }
          respuesta = {
            'token': 'token-de-prueba',
            'admin': body['correo'] == 'admin@example.com',
          };
        case 'GET /api/lessons':
          respuesta = contenido;
        case 'GET /api/progress':
          respuesta = {
            'lecciones': [
              for (final e in guardadas.entries)
                {'leccion_id': e.key, 'estrellas': e.value},
            ],
            'memorama': memorama,
          };
        case 'POST /api/progress':
          final data = jsonDecode(request.body) as Map<String, dynamic>;
          for (final raw in data['lecciones'] as List<dynamic>) {
            final item = raw as Map<String, dynamic>;
            final id = item['id'] as int;
            final value = item['estrellas'] as int;
            if (value > (guardadas[id] ?? 0)) guardadas[id] = value;
          }
          final value = data['memorama'] as int;
          if (value > 0 && (memorama == 0 || value < memorama)) {
            memorama = value;
          }
          respuesta = {'ok': true};
        case 'POST /api/logout':
          respuesta = {'ok': true};
        case 'GET /api/admin/users':
          respuesta = [
            {
              'id': 1,
              'nombre': 'Ana',
              'correo': 'ana@example.com',
              'completadas': 0,
              'estrellas': 0,
              'memorama': null,
            },
          ];
        default:
          return http.Response(jsonEncode({'error': 'Ruta inesperada'}), 404);
      }
      return http.Response(
        jsonEncode(respuesta),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }),
  );
  await tester.binding.setSurfaceSize(const Size(800, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const MyApp());
  await tester.pumpAndSettle();
}

Future<void> entrar(
  WidgetTester tester, {
  String correo = 'ana@example.com',
  String clave = 'valida',
}) async {
  await tester.tap(find.text('Iniciar sesión'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), correo);
  await tester.enterText(find.byType(TextField).at(1), clave);
  await tester.tap(find.text('Acceder'));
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

  testWidgets('Bienvenida accesible en una ventana baja', (tester) async {
    await iniciar(tester);
    await tester.binding.setSurfaceSize(const Size(400, 420));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Registrarse'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Volver atrás'), findsOneWidget);
  });

  testWidgets('La sesión anterior no permite acceder sin autenticar', (
    tester,
  ) async {
    await iniciar(tester, {'correo': 'ana@correo.com'});
    expect(find.text('Iniciar sesión'), findsOneWidget);
    await entrar(tester);
    expect(find.textContaining('Hola, ana'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsNWidgets(4));

    await tester.tap(find.text('Alfabeto'));
    await tester.pump();
    expect(find.textContaining('Completa la lección anterior'), findsOneWidget);
  });

  testWidgets('Lección completa: tarjetas, ejercicios y progreso guardado', (
    tester,
  ) async {
    await iniciar(tester);
    await entrar(tester);
    await tester.tap(find.text('Saludos'));
    await tester.pumpAndSettle();
    expect(find.text('Abrir demostración de LSM'), findsOneWidget);
    expect(
      find.text('Elige dos saludos del video y practícalos.'),
      findsOneWidget,
    );

    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      if (i == 0) {
        expect(find.text('Hola'), findsOneWidget);
        expect(find.text('Abrir imagen · DIF de Puebla'), findsOneWidget);
      }
    }
    await tester.tap(find.text('Ir a los ejercicios'));
    await tester.pumpAndSettle();

    for (var q = 0; q < 5; q++) {
      expect(find.text('Reto ${q + 1} de 5'), findsOneWidget);
      final evaluacion = q == 0 ? 'Necesito practicarla' : 'La hice de memoria';
      await tester.tap(find.text(evaluacion));
      await tester.pumpAndSettle();
    }

    expect(find.text('¡Lección completada!'), findsOneWidget);
    expect(find.text('Señas por repasar: 1'), findsOneWidget);
    expect(progreso.estrellas(0), 2);
    expect(progreso.completada(0), isTrue);
    expect(progreso.desbloqueada(1), isTrue);

    await tester.tap(find.text('Volver al mapa'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock), findsNWidgets(3));

    final recargado = await ProgressStore.cargar();
    await recargado.iniciarSesion();
    expect(recargado.completada(0), isTrue);
  });

  testWidgets(
    'Memorama empareja la palabra con su seña y guarda el resultado',
    (tester) async {
      await iniciar(tester);
      await entrar(tester);
      await tester.tap(find.text('Memorama'));
      await tester.pumpAndSettle();
      expect(find.text('Intentos: 0   •   Mejor: -'), findsOneWidget);

      expect(find.byKey(const ValueKey('carta-2')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('carta-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('carta-1')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Intentos: 1'), findsOneWidget);
      expect(find.text('Hola'), findsOneWidget);
      final imagen = tester.widget<Image>(find.byType(Image));
      expect(
        (imagen.image as NetworkImage).url,
        endsWith('/Saludos/Hola_1.webp'),
      );
      expect(find.text('¡Ganaste!'), findsOneWidget);
      expect(progreso.mejorMemorama, 1);
    },
  );

  testWidgets('Cerrar sesión regresa a la bienvenida', (tester) async {
    await iniciar(tester);
    await entrar(tester);
    await tester.tap(find.text('Progreso'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Registrarse'), findsOneWidget);
    expect(api.token, isNull);
  });

  testWidgets('Rechaza credenciales inválidas', (tester) async {
    await iniciar(tester);
    await entrar(tester, clave: 'incorrecta');
    expect(find.text('Credenciales incorrectas'), findsOneWidget);
    expect(find.text('Administración'), findsNothing);
  });

  testWidgets('Administrador ve usuarios y puede abrir el editor', (
    tester,
  ) async {
    await iniciar(tester);
    await entrar(tester, correo: 'admin@example.com');
    expect(find.text('Administración'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    await tester.tap(find.text('Contenido'));
    await tester.pumpAndSettle();
    expect(find.text('Vista previa de Manos'), findsOneWidget);
    expect(find.textContaining('1 pares en Memorama'), findsOneWidget);
    await tester.tap(find.text('Saludos'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver pareja de Memorama').first);
    await tester.tap(find.text('Ver pareja de Memorama').first);
    await tester.pumpAndSettle();
    expect(find.text('Vista previa de la pareja'), findsOneWidget);
    expect(find.text('Abrir imagen · DIF de Puebla'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear lección'));
    await tester.pumpAndSettle();
    expect(find.text('Agregar ejercicio'), findsOneWidget);
    expect(find.text('Enlace HTTPS de la demostración de LSM'), findsOneWidget);
    expect(find.text('Práctica guiada'), findsOneWidget);
  });

  testWidgets('Migra el progreso anterior a la primera cuenta', (tester) async {
    await iniciar(tester, {
      'estrellas': ['0:3'],
      'memorama_mejor': 8,
    });
    await entrar(tester);
    expect(progreso.estrellas(0), 3);
    expect(progreso.mejorMemorama, 8);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('estrellas'), isNull);
    expect(prefs.getBool('progreso_migrado'), isTrue);
  });

  testWidgets('Manos muestra animaciones y permite practicar un grupo nuevo', (
    tester,
  ) async {
    await iniciar(tester);
    await entrar(tester);
    await tester.tap(find.text('Practicar números con las manos'));
    await tester.pumpAndSettle();
    expect(find.text('Números en LSM'), findsOneWidget);
    expect(find.text('0 · Cero'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '30 a 100'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '100'));
    await tester.pumpAndSettle();
    expect(find.text('100 · Cien'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '10 a 20'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '13'));
    await tester.pumpAndSettle();
    expect(find.text('13 · Trece'), findsOneWidget);
    expect(find.text('Abrir imagen · DIF de Puebla'), findsOneWidget);

    await tester.ensureVisible(find.text('Practicar números'));
    await tester.tap(find.text('Practicar números'));
    await tester.pumpAndSettle();

    for (var pregunta = 0; pregunta < 5; pregunta++) {
      final correcto = List.generate(11, (i) => i + 10).singleWhere(
        (n) => find.byKey(ValueKey('pregunta-mano-$n')).evaluate().isNotEmpty,
      );
      if (pregunta == 0) {
        final incorrecto = tester
            .widgetList<OutlinedButton>(find.byType(OutlinedButton))
            .map((boton) => (boton.child as Text).data!)
            .firstWhere((opcion) => opcion != '$correcto');
        await tester.tap(find.widgetWithText(OutlinedButton, incorrecto));
        await tester.pump();
        expect(find.text('Intenta de nuevo.'), findsOneWidget);
        expect(find.text('Pregunta 1 de 5'), findsOneWidget);
      }
      await tester.tap(find.widgetWithText(OutlinedButton, '$correcto'));
      await tester.pumpAndSettle();
    }

    expect(find.text('¡Práctica terminada!'), findsOneWidget);
    expect(find.text('Intentos incorrectos: 1'), findsOneWidget);
    await tester.tap(find.text('Volver a manos'));
    await tester.pumpAndSettle();
    expect(find.text('13 · Trece'), findsOneWidget);
  });
}
