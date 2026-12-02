import 'package:flutter/material.dart';

import 'api.dart';
import 'content.dart';
import 'progress.dart';

class _Carta {
  const _Carta(this.par, this.vocab, {required this.muestraSena});
  final int par;
  final Vocab vocab;
  final bool muestraSena;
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
  int _partida = 0;
  bool _bloqueado = false;

  @override
  void initState() {
    super.initState();
    _nuevo();
  }

  void _nuevo() {
    _partida++;
    if (lecciones.isEmpty) {
      _cartas = [];
      return;
    }
    final vocab = lecciones[_tema].vocab
        .where((v) => v.sena.isNotEmpty)
        .toList();
    _cartas = [
      for (var i = 0; i < vocab.length; i++) ...[
        _Carta(i, vocab[i], muestraSena: false),
        _Carta(i, vocab[i], muestraSena: true),
      ],
    ]..shuffle();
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
    final partida = _partida;
    if (_cartas[a].par == _cartas[b].par) {
      setState(() {
        _acertadas.addAll([a, b]);
        _volteadas.clear();
      });
      if (_acertadas.length == _cartas.length) {
        await _guardarVictoria(partida);
      }
    } else {
      setState(() => _bloqueado = true);
    }
  }

  void _continuar() {
    setState(() {
      _volteadas.clear();
      _bloqueado = false;
    });
  }

  Future<void> _guardarVictoria(int partida) async {
    if (partida != _partida) return;
    try {
      await progreso.registrarMemorama(_intentos);
      if (mounted && partida == _partida) _mostrarVictoria();
    } on ApiException catch (error) {
      if (!mounted || partida != _partida) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${error.message} No se guardó el resultado.'),
          action: SnackBarAction(
            label: 'Reintentar',
            onPressed: () => _guardarVictoria(partida),
          ),
        ),
      );
    }
  }

  void _mostrarVictoria() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¡Ganaste!'),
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
    if (lecciones.isEmpty) {
      return const Center(
        child: Text(
          'No hay lecciones disponibles.',
          style: TextStyle(color: Colors.white),
        ),
      );
    }
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Row(
            children: [
              for (var i = 0; i < lecciones.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(lecciones[i].titulo),
                    selected: _tema == i,
                    selectedColor: kRosa,
                    onSelected: (_) {
                      if (_tema == i) return;
                      setState(() {
                        _tema = i;
                        _nuevo();
                      });
                    },
                  ),
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'Encuentra la palabra que corresponde a cada seña en LSM.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white),
          ),
        ),
        Text(
          'Intentos: $_intentos   •   Mejor: ${progreso.mejorMemorama == 0 ? '-' : progreso.mejorMemorama}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        Expanded(
          child: _cartas.isEmpty
              ? const Center(
                  child: Text(
                    'Este tema aún no tiene demostraciones individuales.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 860),
                    child: GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 190,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.16,
                          ),
                      itemCount: _cartas.length,
                      itemBuilder: (_, i) => _vista(i),
                    ),
                  ),
                ),
        ),
        if (_bloqueado)
          FilledButton(
            onPressed: _continuar,
            child: const Text('No coinciden · Seguir'),
          )
        else if (_cartas.isNotEmpty)
          TextButton.icon(
            onPressed: () => setState(_nuevo),
            icon: const Icon(Icons.refresh, color: Colors.white),
            label: const Text(
              'Reiniciar',
              style: TextStyle(color: Colors.white),
            ),
          ),
      ],
    );
  }

  Widget _vista(int i) {
    final carta = _cartas[i];
    final acertada = _acertadas.contains(i);
    final visible = _volteadas.contains(i) || acertada;
    return Semantics(
      label: visible ? null : 'Voltear carta ${i + 1}',
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: visible
            ? (acertada ? Colors.green.shade100 : Colors.white)
            : kRosa,
        child: InkWell(
          key: ValueKey('carta-$i'),
          onTap: visible || _bloqueado ? null : () => _tocar(i),
          child: visible
              ? Padding(
                  padding: EdgeInsets.all(acertada ? 5 : 3),
                  child: _cara(carta, acertada),
                )
              : const Icon(Icons.sign_language, color: Colors.white, size: 36),
        ),
      ),
    );
  }

  Widget _cara(_Carta carta, bool acertada) {
    if (carta.muestraSena) {
      return Image.network(
        carta.vocab.sena,
        fit: BoxFit.contain,
        semanticLabel: acertada
            ? 'Seña en LSM de ${carta.vocab.palabra}'
            : 'Demostración de una seña en LSM',
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (_, _, _) => const Center(
          child: Text('Seña no disponible', textAlign: TextAlign.center),
        ),
      );
    }
    return Center(
      child: Text(
        carta.vocab.palabra,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}
