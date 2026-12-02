import 'package:flutter/material.dart';

import 'content.dart';
import 'imagen_sena.dart';

class _Numero {
  const _Numero(this.valor, this.nombre);
  final int valor;
  final String nombre;

  Vocab get vocab => Vocab(
    nombre,
    sena:
        'https://dif.pueblacapital.gob.mx/images/Gifs_LSM/Numeros/$valor.webp',
  );
}

// Animaciones de la categoría Números del DIF de Puebla.
const _numeros = [
  _Numero(0, 'Cero'),
  _Numero(1, 'Uno'),
  _Numero(2, 'Dos'),
  _Numero(3, 'Tres'),
  _Numero(4, 'Cuatro'),
  _Numero(5, 'Cinco'),
  _Numero(6, 'Seis'),
  _Numero(7, 'Siete'),
  _Numero(8, 'Ocho'),
  _Numero(9, 'Nueve'),
  _Numero(10, 'Diez'),
  _Numero(11, 'Once'),
  _Numero(12, 'Doce'),
  _Numero(13, 'Trece'),
  _Numero(14, 'Catorce'),
  _Numero(15, 'Quince'),
  _Numero(16, 'Dieciséis'),
  _Numero(17, 'Diecisiete'),
  _Numero(18, 'Dieciocho'),
  _Numero(19, 'Diecinueve'),
  _Numero(20, 'Veinte'),
  _Numero(30, 'Treinta'),
  _Numero(40, 'Cuarenta'),
  _Numero(50, 'Cincuenta'),
  _Numero(60, 'Sesenta'),
  _Numero(70, 'Setenta'),
  _Numero(80, 'Ochenta'),
  _Numero(90, 'Noventa'),
  _Numero(100, 'Cien'),
];

enum _Grupo {
  inicial('0 a 9', 0, 9),
  hastaVeinte('10 a 20', 10, 20),
  decenas('30 a 100', 30, 100);

  const _Grupo(this.etiqueta, this.minimo, this.maximo);
  final String etiqueta;
  final int minimo;
  final int maximo;

  List<_Numero> get numeros => _numeros
      .where((numero) => numero.valor >= minimo && numero.valor <= maximo)
      .toList();
}

class PracticaManos extends StatefulWidget {
  const PracticaManos({super.key});

  @override
  State<PracticaManos> createState() => _PracticaManosState();
}

class _PracticaManosState extends State<PracticaManos> {
  _Grupo _grupo = _Grupo.inicial;
  int _seleccion = 0;

  @override
  Widget build(BuildContext context) {
    final numeros = _grupo.numeros;
    final numero = numeros[_seleccion];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Números en LSM',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (final grupo in _Grupo.values)
              ChoiceChip(
                label: Text(grupo.etiqueta),
                selected: grupo == _grupo,
                onSelected: (_) {
                  if (_grupo == grupo) return;
                  setState(() {
                    _grupo = grupo;
                    _seleccion = 0;
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            for (var i = 0; i < numeros.length; i++)
              ChoiceChip(
                label: Text('${numeros[i].valor}'),
                selected: i == _seleccion,
                selectedColor: kRosa,
                onSelected: (_) => setState(() => _seleccion = i),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Número anterior',
                      onPressed: _seleccion == 0
                          ? null
                          : () => setState(() => _seleccion--),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${numero.valor} · ${numero.nombre}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Número siguiente',
                      onPressed: _seleccion == numeros.length - 1
                          ? null
                          : () => setState(() => _seleccion++),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                ImagenSena(vocab: numero.vocab),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: kRosa),
          onPressed: () => Navigator.push(
            context,
            rutaAnimada(_EjercicioManos(grupo: _grupo)),
          ),
          icon: const Icon(Icons.touch_app),
          label: const Text('Practicar números'),
        ),
      ],
    );
  }
}

class _EjercicioManos extends StatefulWidget {
  const _EjercicioManos({required this.grupo});
  final _Grupo grupo;

  @override
  State<_EjercicioManos> createState() => _EjercicioManosState();
}

class _EjercicioManosState extends State<_EjercicioManos> {
  late var _preguntas = _crearPreguntas();
  int _indice = 0;
  int _errores = 0;
  bool get _terminado => _indice == _preguntas.length;

  List<(_Numero, List<_Numero>)> _crearPreguntas() {
    final numeros = widget.grupo.numeros..shuffle();
    return [
      for (final respuesta in numeros.take(5))
        (
          respuesta,
          ([
            respuesta,
            ...([...numeros]
                  ..remove(respuesta)
                  ..shuffle())
                .take(3),
          ]..shuffle()),
        ),
    ];
  }

  void _responder(int valor) {
    if (_terminado) return;
    if (valor != _preguntas[_indice].$1.valor) {
      setState(() => _errores++);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Intenta de nuevo.')));
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _indice++);
  }

  void _reiniciar() {
    setState(() {
      _preguntas = _crearPreguntas();
      _indice = 0;
      _errores = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kFondoClaro,
      appBar: AppBar(
        title: Text('Practicar números · ${widget.grupo.etiqueta}'),
        backgroundColor: kMorado,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(child: _terminado ? _resultado() : _pregunta()),
    );
  }

  Widget _pregunta() {
    final (numero, opciones) = _preguntas[_indice];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Pregunta ${_indice + 1} de ${_preguntas.length}',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: _indice / _preguntas.length),
        const SizedBox(height: 16),
        const Text(
          '¿Qué número ves en LSM?',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20),
        ),
        const SizedBox(height: 8),
        ImagenSena(
          key: ValueKey('pregunta-mano-${numero.valor}'),
          vocab: numero.vocab,
          etiqueta: 'Animación de la seña del número que debes identificar',
          mostrarFuente: false,
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          children: [
            for (final opcion in opciones)
              OutlinedButton(
                onPressed: () => _responder(opcion.valor),
                child: Text('${opcion.valor}'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _resultado() {
    return Center(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.celebration, color: kRosa, size: 64),
          const Text(
            '¡Práctica terminada!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24),
          ),
          Text('Intentos incorrectos: $_errores', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Center(
            child: FilledButton(
              onPressed: _reiniciar,
              child: const Text('Practicar otra vez'),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Volver a manos'),
            ),
          ),
        ],
      ),
    );
  }
}
