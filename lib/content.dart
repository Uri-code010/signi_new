import 'package:flutter/material.dart';

const kMorado = Color(0xFFA88CE0);
const kRosa = Color(0xFFFF69B4);
const kFondoClaro = Color(0xFFF7F1FF);

/// Palabra en español y URL de la imagen de su seña en LSM.
class Vocab {
  const Vocab(this.palabra, {this.sena = ''});
  final String palabra;
  final String sena;
}

class Leccion {
  const Leccion({
    this.id = 0,
    required this.titulo,
    required this.icono,
    required this.intro,
    required this.vocab,
    this.practica = '',
    this.recurso = '',
  });

  final int id;
  final String titulo;
  final IconData icono;
  final String intro;
  final List<Vocab> vocab;
  final String practica;
  final String recurso;
}

// Contenido demostrativo introductorio. Las señas deben validarse con
// especialistas o intérpretes de LSM antes de un uso real.
final lecciones = <Leccion>[
  Leccion(
    id: 1,
    titulo: 'Saludos',
    icono: Icons.waving_hand,
    intro:
        'En LSM los saludos combinan la seña con la expresión facial. '
        'Observa videos de personas señantes para aprender el movimiento correcto.',
    vocab: [
      Vocab('Hola'),
      Vocab('Buenos días'),
      Vocab('Buenas noches'),
      Vocab('Gracias'),
      Vocab('Amigo'),
      Vocab('Perdón'),
    ],
  ),
  Leccion(
    id: 2,
    titulo: 'Alfabeto',
    icono: Icons.abc,
    intro:
        'El alfabeto manual representa letras con la configuración de la mano. '
        'Aquí asocias cada letra con una palabra que empieza con ella.',
    vocab: [
      Vocab('A de Árbol'),
      Vocab('B de Barco'),
      Vocab('C de Casa'),
      Vocab('D de Dado'),
      Vocab('E de Estrella'),
      Vocab('F de Flor'),
    ],
  ),
  Leccion(
    id: 3,
    titulo: 'Números',
    icono: Icons.pin,
    intro:
        'Los números se expresan con configuraciones y movimientos de las manos. '
        'Su forma puede variar según el contexto.',
    vocab: [
      Vocab('Uno'),
      Vocab('Dos'),
      Vocab('Tres'),
      Vocab('Cuatro'),
      Vocab('Cinco'),
      Vocab('Seis'),
    ],
  ),
  Leccion(
    id: 4,
    titulo: 'Familia',
    icono: Icons.family_restroom,
    intro: 'Aprender vocabulario familiar ayuda a conversar sobre personas cercanas.',
    vocab: [
      Vocab('Mamá'),
      Vocab('Papá'),
      Vocab('Hermano'),
      Vocab('Hermana'),
      Vocab('Abuela'),
      Vocab('Abuelo'),
    ],
  ),
  Leccion(
    id: 5,
    titulo: 'Colores',
    icono: Icons.palette,
    intro:
        'Los colores sirven para describir objetos y situaciones cotidianas.',
    vocab: [
      Vocab('Rojo'),
      Vocab('Azul'),
      Vocab('Verde'),
      Vocab('Amarillo'),
      Vocab('Morado'),
      Vocab('Naranja'),
    ],
  ),
];

void actualizarLecciones(List<dynamic> datos) {
  lecciones
    ..clear()
    ..addAll(
      datos.map((dato) {
        final item = dato as Map<String, dynamic>;
        return Leccion(
          id: item['id'] as int,
          titulo: item['titulo'] as String,
          intro: item['intro'] as String,
          practica: item['practica'] as String? ?? '',
          recurso: item['recurso'] as String? ?? '',
          icono: switch (item['titulo']) {
            'Saludos' => Icons.waving_hand,
            'Alfabeto' => Icons.abc,
            'Números' => Icons.pin,
            'Familia' => Icons.family_restroom,
            'Colores' => Icons.palette,
            'Presentación personal' => Icons.badge_outlined,
            'Emociones' => Icons.sentiment_satisfied_alt,
            'Transporte' => Icons.directions_bus,
            _ => Icons.sign_language,
          },
          vocab: (item['vocab'] as List<dynamic>).map((v) {
            final entrada = v as Map<String, dynamic>;
            return Vocab(
              entrada['palabra'] as String,
              sena: entrada['sena'] as String? ?? '',
            );
          }).toList(),
        );
      }),
    );
}

/// Transición común: desvanecer + deslizar desde abajo.
Route<T> rutaAnimada<T>(Widget pantalla) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => pantalla,
    transitionsBuilder: (_, animation, _, child) {
      final curva = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curva,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(curva),
          child: child,
        ),
      );
    },
  );
}
