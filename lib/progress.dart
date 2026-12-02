import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'content.dart';

late ProgressStore progreso;

class ProgressStore extends ChangeNotifier {
  ProgressStore._(this._prefs);

  final SharedPreferences _prefs;
  final Map<int, int> _estrellas = {};
  int _memorama = 0;

  static Future<ProgressStore> cargar() async =>
      ProgressStore._(await SharedPreferences.getInstance());

  Future<void> iniciarSesion() async {
    if (!(_prefs.getBool('progreso_migrado') ?? false)) {
      final anterior = _prefs.getStringList('estrellas') ?? [];
      final migracion = <Map<String, int>>[];
      for (final entrada in anterior) {
        final partes = entrada.split(':');
        if (partes.length != 2) {
          throw const ApiException('El progreso local anterior es inválido.');
        }
        final indice = int.tryParse(partes[0]);
        final estrellas = int.tryParse(partes[1]);
        if (indice == null ||
            indice < 0 ||
            indice > 4 ||
            estrellas == null ||
            estrellas < 1 ||
            estrellas > 3) {
          throw const ApiException('El progreso local anterior es inválido.');
        }
        migracion.add({'id': indice + 1, 'estrellas': estrellas});
      }
      await api.request(
        'POST',
        '/api/progress',
        body: {
          'lecciones': migracion,
          'memorama': _prefs.getInt('memorama_mejor') ?? 0,
        },
      );
      if (!await _prefs.setBool('progreso_migrado', true)) {
        throw const ApiException('No se pudo confirmar la migración local.');
      }
      await _prefs.remove('estrellas');
      await _prefs.remove('memorama_mejor');
      await _prefs.remove('correo');
    }
    final datos =
        await api.request('GET', '/api/progress') as Map<String, dynamic>;
    _estrellas.clear();
    for (final item in datos['lecciones'] as List<dynamic>) {
      final entry = item as Map<String, dynamic>;
      _estrellas[entry['leccion_id'] as int] = entry['estrellas'] as int;
    }
    _memorama = datos['memorama'] as int;
    notifyListeners();
  }

  int estrellas(int indice) => _estrellas[lecciones[indice].id] ?? 0;
  bool completada(int indice) => estrellas(indice) > 0;
  int get totalCompletadas =>
      lecciones.where((l) => _estrellas.containsKey(l.id)).length;
  int get totalEstrellas =>
      lecciones.fold(0, (total, l) => total + (_estrellas[l.id] ?? 0));
  bool desbloqueada(int indice) =>
      indice == 0 || completada(indice) || completada(indice - 1);
  int get mejorMemorama => _memorama;

  Future<void> completar(int indice, int estrellas) async {
    final id = lecciones[indice].id;
    await api.request(
      'POST',
      '/api/progress',
      body: {
        'lecciones': [
          {'id': id, 'estrellas': estrellas},
        ],
        'memorama': 0,
      },
    );
    if (estrellas > (_estrellas[id] ?? 0)) _estrellas[id] = estrellas;
    notifyListeners();
  }

  Future<void> registrarMemorama(int intentos) async {
    await api.request(
      'POST',
      '/api/progress',
      body: {'lecciones': [], 'memorama': intentos},
    );
    if (_memorama == 0 || intentos < _memorama) _memorama = intentos;
    notifyListeners();
  }

  Future<void> reiniciar() async {
    await api.request('DELETE', '/api/progress');
    _estrellas.clear();
    _memorama = 0;
    notifyListeners();
  }

  Future<void> cerrarSesion() async {
    try {
      await api.salir();
    } finally {
      _estrellas.clear();
      _memorama = 0;
      notifyListeners();
    }
  }
}
