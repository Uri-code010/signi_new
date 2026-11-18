import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Instancia global, inicializada en main() antes de runApp.
late ProgressStore progreso;

/// Progreso guardado localmente con shared_preferences.
class ProgressStore extends ChangeNotifier {
  ProgressStore._(this._prefs) {
    _estrellas = {
      for (final e in _prefs.getStringList(_kEstrellas) ?? <String>[])
        int.parse(e.split(':')[0]): int.parse(e.split(':')[1]),
    };
  }

  static const _kEstrellas = 'estrellas';
  static const _kMemorama = 'memorama_mejor';
  static const _kCorreo = 'correo';

  final SharedPreferences _prefs;
  late Map<int, int> _estrellas;

  static Future<ProgressStore> cargar() async =>
      ProgressStore._(await SharedPreferences.getInstance());

  /// Estrellas (1-3) por lección completada.
  int estrellas(int leccion) => _estrellas[leccion] ?? 0;
  bool completada(int leccion) => _estrellas.containsKey(leccion);
  int get totalCompletadas => _estrellas.length;
  int get totalEstrellas => _estrellas.values.fold(0, (a, b) => a + b);

  /// Una lección está desbloqueada si la anterior está completada.
  bool desbloqueada(int leccion) => leccion == 0 || completada(leccion - 1);

  /// Mejor número de intentos en el memorama (0 = sin registro).
  int get mejorMemorama => _prefs.getInt(_kMemorama) ?? 0;

  String? get correo => _prefs.getString(_kCorreo);

  Future<void> guardarCorreo(String correo) => _prefs.setString(_kCorreo, correo);
  Future<void> cerrarSesion() => _prefs.remove(_kCorreo);

  Future<void> completar(int leccion, int estrellas) async {
    final actual = _estrellas[leccion] ?? 0;
    _estrellas[leccion] = estrellas > actual ? estrellas : actual;
    await _guardar();
  }

  Future<void> registrarMemorama(int intentos) async {
    final mejor = mejorMemorama;
    if (mejor == 0 || intentos < mejor) {
      await _prefs.setInt(_kMemorama, intentos);
      notifyListeners();
    }
  }

  Future<void> reiniciar() async {
    _estrellas.clear();
    await _prefs.remove(_kMemorama);
    await _guardar();
  }

  Future<void> _guardar() async {
    await _prefs.setStringList(
      _kEstrellas,
      [for (final e in _estrellas.entries) '${e.key}:${e.value}'],
    );
    notifyListeners();
  }
}
