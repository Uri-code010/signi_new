import 'dart:math';

import 'package:flutter/material.dart';

import 'content.dart';
import 'progress.dart';

class _Carta {
  _Carta(this.par, this.texto, this.esEmoji);
  final int par;
  final String texto;
  final bool esEmoji;
}

class MemoramaScreen extends StatefulWidget {
  const MemoramaScreen({super.key});

  @override
  State<MemoramaScreen> createState() => _MemoramaScreenState();
}

class _MemoramaScreenState extends State<MemoramaScreen> {
  int _tema = 0;
  late List<_Carta> _cartas;
  final Set<int> _volteadas = {};
  final Set<int> _acertadas = {};
  int _intentos = 0;
  bool _bloqueado = false;

  @override
  void initState() {
    super.initState();
    _nuevo();
  }

  void _nuevo() {
    final vocab = lecciones[_tema].vocab;
    _cartas = [
      for (var i = 0; i < vocab.length; i++) ...[
        _Carta(i, vocab[i].emoji, true),
        _Carta(i, vocab[i].palabra, false),
      ],
    ]..shuffle(Random());
    _volteadas.clear();
    _acertadas.clear();
    _intentos = 0;
    _bloqueado = false;
  }

  Future<void> _tocar(int i) async {
    if (_bloqueado || _volteadas.contains(i) || _acertadas.contains(i)) return;
    setState(() => _volteadas.add(i));
    if (_volteadas.length < 2) return;

    setState(() => _intentos++);
    final [a, b] = _volteadas.toList();
    if (_cartas[a].par == _cartas[b].par) {
      setState(() {
        _acertadas.addAll([a, b]);
        _volteadas.clear();
      });
      if (_acertadas.length == _cartas.length) {
        await progreso.registrarMemorama(_intentos);
        if (mounted) _mostrarVictoria();
      }
    } else {
      setState(() => _bloqueado = true);
      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      setState(() {
        _volteadas.clear();
        _bloqueado = false;
      });
    }
  }

  void _mostrarVictoria() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¡Ganaste! 🎉'),
        content: Text('Lo lograste en $_intentos intentos.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(_nuevo);
            },
            child: const Text('Jugar de nuevo'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < lecciones.length; i++)
                ChoiceChip(
                  label: Text(lecciones[i].titulo),
                  selected: _tema == i,
                  selectedColor: kRosa,
                  labelStyle: TextStyle(color: _tema == i ? Colors.white : null),
                  onSelected: (_) => setState(() {
                    _tema = i;
                    _nuevo();
                  }),
                ),
            ],
          ),
        ),
        Text(
          'Intentos: $_intentos   •   Mejor: ${progreso.mejorMemorama == 0 ? '-' : progreso.mejorMemorama}',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 130,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: _cartas.length,
            itemBuilder: (_, i) => _vista(i),
          ),
        ),
        TextButton.icon(
          onPressed: () => setState(_nuevo),
          icon: const Icon(Icons.refresh, color: Colors.white),
          label: const Text('Reiniciar', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  Widget _vista(int i) {
    final carta = _cartas[i];
    final arriba = _volteadas.contains(i) || _acertadas.contains(i);
    return GestureDetector(
      key: ValueKey('carta-$i'),
      onTap: () => _tocar(i),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: arriba ? pi : 0),
        duration: const Duration(milliseconds: 350),
        builder: (_, angulo, _) {
          final frente = angulo > pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angulo),
            child: Container(
              decoration: BoxDecoration(
                color: frente
                    ? (_acertadas.contains(i) ? Colors.green.shade100 : Colors.white)
                    : kRosa,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(6),
              child: frente
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(pi),
                      child: FittedBox(
                        child: Text(
                          carta.texto,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: carta.esEmoji ? 40 : 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                  : const Icon(Icons.sign_language, color: Colors.white, size: 36),
            ),
          );
        },
      ),
    );
  }
}
