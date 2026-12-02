import 'package:flutter/material.dart';

import 'api.dart';
import 'content.dart';
import 'imagen_sena.dart';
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
                  child: p == 0 ? _intro() : _tarjeta(_leccion.vocab[p - 1]),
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
      child: SingleChildScrollView(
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
              if (_leccion.recurso.isNotEmpty) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => abrirRecurso(context, _leccion.recurso),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Abrir demostración de LSM'),
                ),
              ],
              if (_leccion.practica.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Práctica guiada',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(_leccion.practica, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 16),
              const Text(
                'Desliza para ver el vocabulario →',
                style: TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tarjeta(Vocab v) {
    return Card(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                v.palabra,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ImagenSena(vocab: v),
            ],
          ),
        ),
      ),
    );
  }
}

class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({super.key, required this.index});
  final int index;

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  late List<Vocab> _retos = _generar();
  int _actual = 0;
  int _porRevisar = 0;
  bool _guardando = false;
  bool _mostrarSena = false;
  bool _terminado = false;

  Leccion get _leccion => lecciones[widget.index];

  List<Vocab> _generar() {
    final vocab = [..._leccion.vocab]..shuffle();
    return vocab.take(5).toList();
  }

  int get _estrellas => _porRevisar == 0 ? 3 : (_porRevisar <= 2 ? 2 : 1);

  Future<void> _registrar({required bool lograda}) async {
    if (_guardando) return;
    if (_actual < _retos.length - 1) {
      setState(() {
        if (!lograda) _porRevisar++;
        _actual++;
        _mostrarSena = false;
      });
      return;
    }
    setState(() {
      if (!lograda) _porRevisar++;
      _guardando = true;
    });
    try {
      await progreso.completar(widget.index, _estrellas);
      if (mounted) setState(() => _terminado = true);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (!lograda) _porRevisar--;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _repetir() {
    setState(() {
      _retos = _generar();
      _actual = 0;
      _porRevisar = 0;
      _mostrarSena = false;
      _terminado = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kFondoClaro,
      appBar: AppBar(
        title: Text('Práctica en LSM: ${_leccion.titulo}'),
        backgroundColor: kMorado,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(child: _terminado ? _resultado() : _reto()),
    );
  }

  Widget _reto() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Reto ${_actual + 1} de ${_retos.length}',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: _actual / _retos.length),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('Haz esta seña de memoria'),
                const SizedBox(height: 8),
                Text(
                  _retos[_actual].palabra,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                if (_mostrarSena)
                  ImagenSena(vocab: _retos[_actual])
                else if (_retos[_actual].sena.isNotEmpty)
                  OutlinedButton(
                    onPressed: () => setState(() => _mostrarSena = true),
                    child: const Text('Ver la seña'),
                  ),
              ],
            ),
          ),
        ),
        if (_leccion.recurso.isNotEmpty)
          TextButton.icon(
            onPressed: () => abrirRecurso(context, _leccion.recurso),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Volver a ver la demostración'),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _guardando ? null : () => _registrar(lograda: true),
          child: const Text('La hice de memoria'),
        ),
        OutlinedButton(
          onPressed: _guardando ? null : () => _registrar(lograda: false),
          child: const Text('Necesito practicarla'),
        ),
      ],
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
                  builder: (_, v, child) =>
                      Transform.scale(scale: v, child: child),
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
          Text('Señas por repasar: $_porRevisar'),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kRosa,
              padding: const EdgeInsets.all(16),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Volver al mapa'),
          ),
          TextButton(
            onPressed: _repetir,
            child: const Text('Repetir práctica'),
          ),
        ],
      ),
    );
  }
}
