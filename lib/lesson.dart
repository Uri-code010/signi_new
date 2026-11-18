import 'dart:math';

import 'package:flutter/material.dart';

import 'content.dart';
import 'progress.dart';

// ==========================================
// LECCIÓN: tarjetas de vocabulario
// ==========================================
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.index});
  final int index;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final _pageController = PageController();
  int _pagina = 0;

  Leccion get _leccion => lecciones[widget.index];
  // Página 0 = introducción, después una tarjeta por palabra.
  int get _total => _leccion.vocab.length + 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _siguiente() {
    if (_pagina < _total - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pushReplacement(
        context,
        rutaAnimada(ExerciseScreen(index: widget.index)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ultima = _pagina == _total - 1;
    return Scaffold(
      backgroundColor: kFondoClaro,
      appBar: AppBar(
        title: Text(_leccion.titulo),
        backgroundColor: kMorado,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: (_pagina + 1) / _total),
                duration: const Duration(milliseconds: 300),
                builder: (_, valor, _) => LinearProgressIndicator(
                  value: valor,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  color: kRosa,
                  backgroundColor: kMorado.withValues(alpha: 0.25),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _total,
                onPageChanged: (p) => setState(() => _pagina = p),
                itemBuilder: (_, p) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: p == 0 ? _intro() : _tarjeta(_leccion.vocab[p - 1], p),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kRosa,
                    padding: const EdgeInsets.all(16),
                  ),
                  onPressed: _siguiente,
                  child: Text(ultima ? 'Ir a los ejercicios' : 'Siguiente'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _intro() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_leccion.icono, size: 80, color: kMorado),
            const SizedBox(height: 20),
            Text(
              'Aprendamos: ${_leccion.titulo}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Text(
              _leccion.intro,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, height: 1.5),
            ),
            const SizedBox(height: 16),
            const Text(
              'Desliza para ver el vocabulario →',
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjeta(Vocab v, int numero) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<double>(
              key: ValueKey('${widget.index}-$numero'),
              tween: Tween(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.elasticOut,
              builder: (_, escala, child) => Transform.scale(scale: escala, child: child),
              child: Text(v.emoji, style: const TextStyle(fontSize: 96)),
            ),
            const SizedBox(height: 20),
            Text(
              v.palabra,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'Busca esta seña en videos de personas señantes de LSM y practícala frente a un espejo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// EJERCICIOS VISUALES
// ==========================================
class _Pregunta {
  _Pregunta(this.vocab, this.emojiAPalabra, this.opciones);
  final Vocab vocab;
  final bool emojiAPalabra;
  final List<Vocab> opciones;
}

class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({super.key, required this.index});
  final int index;

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  static const _numPreguntas = 5;
  final _azar = Random();
  late List<_Pregunta> _preguntas = _generar();
  int _actual = 0;
  int _errores = 0;
  Vocab? _elegida;
  bool _terminado = false;

  Leccion get _leccion => lecciones[widget.index];

  List<_Pregunta> _generar() {
    final base = [..._leccion.vocab]..shuffle(_azar);
    return [
      for (var i = 0; i < _numPreguntas; i++)
        _Pregunta(
          base[i],
          i.isEven,
          ([..._leccion.vocab]
                ..remove(base[i])
                ..shuffle(_azar))
              .take(2)
              .followedBy([base[i]])
              .toList()
            ..shuffle(_azar),
        ),
    ];
  }

  int get _estrellas => _errores == 0 ? 3 : (_errores <= 2 ? 2 : 1);

  Future<void> _responder(Vocab v) async {
    if (_elegida != null) return;
    final correcta = v == _preguntas[_actual].vocab;
    setState(() {
      _elegida = v;
      if (!correcta) _errores++;
    });
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    if (_actual == _numPreguntas - 1) {
      await progreso.completar(widget.index, _estrellas);
      if (!mounted) return;
      setState(() => _terminado = true);
    } else {
      setState(() {
        _actual++;
        _elegida = null;
      });
    }
  }

  void _repetir() {
    setState(() {
      _preguntas = _generar();
      _actual = 0;
      _errores = 0;
      _elegida = null;
      _terminado = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kFondoClaro,
      appBar: AppBar(
        title: Text('Ejercicios: ${_leccion.titulo}'),
        backgroundColor: kMorado,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _terminado
              ? _resultado()
              : KeyedSubtree(key: ValueKey(_actual), child: _pregunta()),
        ),
      ),
    );
  }

  Widget _pregunta() {
    final p = _preguntas[_actual];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Pregunta ${_actual + 1} de $_numPreguntas',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  p.emojiAPalabra
                      ? '¿Qué palabra corresponde a esta imagen?'
                      : '¿Qué imagen corresponde a esta palabra?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17),
                ),
                const SizedBox(height: 16),
                p.emojiAPalabra
                    ? Text(p.vocab.emoji, style: const TextStyle(fontSize: 80))
                    : Text(
                        p.vocab.palabra,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                      ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (final o in p.opciones) _opcion(p, o),
      ],
    );
  }

  Widget _opcion(_Pregunta p, Vocab o) {
    Color color = Colors.white;
    if (_elegida != null) {
      if (o == p.vocab) {
        color = Colors.green.shade200;
      } else if (o == _elegida) {
        color = Colors.red.shade200;
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kMorado, width: 2),
        ),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              p.emojiAPalabra ? o.palabra : o.emoji,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: p.emojiAPalabra ? 20 : 44),
            ),
            onTap: () => _responder(o),
          ),
        ),
      ),
    );
  }

  Widget _resultado() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 3; i++)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 400 + i * 250),
                  curve: Curves.elasticOut,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: Icon(
                    i <= _estrellas ? Icons.star : Icons.star_border,
                    size: 64,
                    color: kRosa,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            '¡Lección completada!',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('Errores: $_errores'),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kRosa,
              padding: const EdgeInsets.all(16),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Volver al mapa'),
          ),
          TextButton(onPressed: _repetir, child: const Text('Repetir ejercicios')),
        ],
      ),
    );
  }
}
