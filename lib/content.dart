import 'package:flutter/material.dart';

const kMorado = Color(0xFFA88CE0);
const kRosa = Color(0xFFFF69B4);
const kFondoClaro = Color(0xFFF7F1FF);

/// Elemento de vocabulario. [emoji] es la referencia visual.
class Vocab {
  const Vocab(this.palabra, this.emoji);
  final String palabra;
  final String emoji;
}

class Leccion {
  const Leccion({
    required this.titulo,
    required this.icono,
    required this.intro,
    required this.vocab,
  });

  final String titulo;
  final IconData icono;
  final String intro;
  final List<Vocab> vocab;
}

// Contenido demostrativo introductorio. Las señas deben validarse con
// especialistas o intérpretes de LSM antes de un uso real.
const lecciones = <Leccion>[
  Leccion(
    titulo: 'Saludos',
    icono: Icons.waving_hand,
    intro:
        'En LSM los saludos combinan la seña con la expresión facial. '
        'Observa videos de personas señantes para aprender el movimiento correcto.',
    vocab: [
      Vocab('Hola', '👋'),
      Vocab('Buenos días', '🌅'),
      Vocab('Buenas noches', '🌙'),
      Vocab('Gracias', '🙏'),
      Vocab('Amigo', '🤝'),
      Vocab('Perdón', '😔'),
    ],
  ),
  Leccion(
    titulo: 'Alfabeto',
    icono: Icons.abc,
    intro:
        'El alfabeto manual representa letras con la configuración de la mano. '
        'Aquí asocias cada letra con una palabra que empieza con ella.',
    vocab: [
      Vocab('A de Árbol', '🌳'),
      Vocab('B de Barco', '⛵'),
      Vocab('C de Casa', '🏠'),
      Vocab('D de Dado', '🎲'),
      Vocab('E de Estrella', '⭐'),
      Vocab('F de Flor', '🌸'),
    ],
  ),
  Leccion(
    titulo: 'Números',
    icono: Icons.pin,
    intro:
        'Los números se expresan con configuraciones y movimientos de las manos. '
        'Su forma puede variar según el contexto.',
    vocab: [
      Vocab('Uno', '1'),
      Vocab('Dos', '2'),
      Vocab('Tres', '3'),
      Vocab('Cuatro', '4'),
      Vocab('Cinco', '5'),
      Vocab('Seis', '6'),
    ],
  ),
  Leccion(
    titulo: 'Familia',
    icono: Icons.family_restroom,
    intro:
        'Aprender vocabulario familiar ayuda a conversar sobre personas cercanas.',
    vocab: [
      Vocab('Mamá', '👩'),
      Vocab('Papá', '👨'),
      Vocab('Hermano', '👦'),
      Vocab('Hermana', '👧'),
      Vocab('Abuela', '👵'),
      Vocab('Abuelo', '👴'),
    ],
  ),
  Leccion(
    titulo: 'Colores',
    icono: Icons.palette,
    intro: 'Los colores sirven para describir objetos y situaciones cotidianas.',
    vocab: [
      Vocab('Rojo', '🔴'),
      Vocab('Azul', '🔵'),
      Vocab('Verde', '🟢'),
      Vocab('Amarillo', '🟡'),
      Vocab('Morado', '🟣'),
      Vocab('Naranja', '🟠'),
    ],
  ),
];

/// Transición común: desvanecer + deslizar desde abajo.
Route<T> rutaAnimada<T>(Widget pantalla) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => pantalla,
    transitionsBuilder: (_, animation, _, child) {
      final curva = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curva,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(curva),
          child: child,
        ),
      );
    },
  );
}
