import 'package:flutter/material.dart';

import 'api.dart';
import 'content.dart';
import 'imagen_sena.dart';
import 'main.dart' show WelcomeScreen;
import 'practica_manos.dart';
import 'progress.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.correo});
  final String correo;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int tab = 0;
  String busqueda = '';
  List<dynamic> usuarios = [];
  bool cargando = true;
  String? error;

  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    setState(() {
      cargando = true;
      error = null;
    });
    try {
      final users =
          await api.request('GET', '/api/admin/users') as List<dynamic>;
      final lessons = await api.request('GET', '/api/lessons') as List<dynamic>;
      actualizarLecciones(lessons);
      if (!mounted) return;
      setState(() {
        usuarios = users;
        cargando = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
          cargando = false;
        });
      }
    }
  }

  Future<void> detalle(Map<String, dynamic> usuario) async {
    try {
      final entries = await api.request(
        'GET',
        '/api/admin/progress?user=${usuario['id']}',
      ) as List<dynamic>;
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Progreso de ${usuario['nombre']}'),
          content: SizedBox(
            width: 400,
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  'Mejor marca de Memorama · ${usuario['memorama'] == null ? 'Sin partidas' : '${usuario['memorama']} intentos'}',
                ),
                const Divider(),
                if (entries.isEmpty)
                  const Text('Aún no tiene lecciones completadas.'),
                for (final e in entries.cast<Map<String, dynamic>>())
                  ListTile(
                    title: Text(
                      '${e['titulo']}${e['activa'] == 0 ? ' (eliminada)' : ''}',
                    ),
                    trailing: Text('${e['estrellas']} ★'),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      mostrarError(e.message);
    }
  }

  void mostrarError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _tarjetaContenido(Leccion leccion) {
    final conSena = leccion.vocab
        .where((vocab) => vocab.sena.isNotEmpty)
        .length;
    return Card(
      child: ListTile(
        title: Text(leccion.titulo),
        subtitle: Text(
          '$conSena de ${leccion.vocab.length} palabras con seña · '
          '$conSena pares en Memorama\n'
          '${leccion.recurso.isEmpty ? 'Sin recurso de la lección' : 'Recurso de la lección disponible'}',
        ),
        isThreeLine: true,
        onTap: () => editar(leccion),
        trailing: IconButton(
          tooltip: 'Eliminar ${leccion.titulo}',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => eliminar(leccion),
        ),
      ),
    );
  }

  Future<void> editar([Leccion? leccion]) async {
    final guardado = await Navigator.push<bool>(
      context,
      rutaAnimada(EditorLeccion(leccion: leccion)),
    );
    if (!mounted || guardado != true) return;
    await cargar();
  }

  Future<void> eliminar(Leccion leccion) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar lección'),
        content: Text(
          '¿Eliminar "${leccion.titulo}"? Ya no aparecerá en el mapa. El historial de progreso se conservará.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    try {
      await api.request('DELETE', '/api/admin/lessons/${leccion.id}');
      await cargar();
    } on ApiException catch (e) {
      mostrarError(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibles = usuarios.where((u) {
      final item = u as Map<String, dynamic>;
      return '${item['nombre']} ${item['correo']}'.toLowerCase().contains(
        busqueda.toLowerCase(),
      );
    }).toList();
    return Scaffold(
      backgroundColor: kFondoClaro,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: kMorado,
        foregroundColor: Colors.white,
        title: const Text('Administración'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: cargar,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () async {
              try {
                await progreso.cerrarSesion();
              } on ApiException catch (e) {
                mostrarError(e.message);
              }
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                rutaAnimada(const WelcomeScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error!),
                  TextButton(
                    onPressed: cargar,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            )
          : tab == 0
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Administrador: ${widget.correo}'),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      '${usuarios.length} usuarios · ${lecciones.length} lecciones activas · '
                      '${usuarios.fold<int>(0, (n, u) => n + ((u as Map<String, dynamic>)['completadas'] as num).toInt())} lecciones completadas',
                    ),
                  ),
                ),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Buscar por nombre o correo',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => busqueda = value),
                ),
                if (visibles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No hay usuarios para mostrar.'),
                  ),
                for (final raw in visibles)
                  Builder(
                    builder: (context) {
                      final u = raw as Map<String, dynamic>;
                      return Card(
                        child: ListTile(
                          title: Text(u['nombre'] as String),
                          subtitle: Text(
                            '${u['correo']}\n${u['completadas']} lecciones · ${u['estrellas']} estrellas · Memorama: ${u['memorama'] ?? '-'}',
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => detalle(u),
                        ),
                      );
                    },
                  ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.sign_language),
                    title: const Text('Vista previa de Manos'),
                    subtitle: const Text(
                      'Números animados y práctica por grupos',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push<void>(
                      context,
                      rutaAnimada(
                        Scaffold(
                          appBar: AppBar(
                            title: const Text('Vista previa de Manos'),
                          ),
                          backgroundColor: kMorado,
                          body: const SafeArea(child: PracticaManos()),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: () => editar(),
                    icon: const Icon(Icons.add),
                    label: const Text('Crear lección'),
                  ),
                ),
                const SizedBox(height: 12),
                for (final leccion in lecciones) _tarjetaContenido(leccion),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people), label: 'Usuarios'),
          NavigationDestination(
            icon: Icon(Icons.menu_book),
            label: 'Contenido',
          ),
        ],
      ),
    );
  }
}

class EditorLeccion extends StatefulWidget {
  const EditorLeccion({super.key, this.leccion});
  final Leccion? leccion;

  @override
  State<EditorLeccion> createState() => _EditorLeccionState();
}

class _EditorLeccionState extends State<EditorLeccion> {
  late final titulo = TextEditingController(text: widget.leccion?.titulo);
  late final intro = TextEditingController(text: widget.leccion?.intro);
  late final palabras = [
    for (final v in widget.leccion?.vocab ?? <Vocab>[])
      (
        TextEditingController(text: v.palabra),
        TextEditingController(text: v.sena),
      ),
  ];
  late final practica = TextEditingController(text: widget.leccion?.practica);
  late final recurso = TextEditingController(text: widget.leccion?.recurso);
  bool guardando = false;
  final _formulario = GlobalKey<FormState>();

  String? _obligatorio(String? valor) =>
      (valor == null || valor.trim().isEmpty) ? 'Completa este campo.' : null;

  String? _validarEnlace(String? texto) {
    final enlace = texto?.trim() ?? '';
    if (enlace.isEmpty) return null;
    final uri = Uri.tryParse(enlace);
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? null
        : 'Usa un enlace HTTPS válido.';
  }

  @override
  void dispose() {
    titulo.dispose();
    intro.dispose();
    practica.dispose();
    recurso.dispose();
    for (final (palabra, sena) in palabras) {
      palabra.dispose();
      sena.dispose();
    }
    super.dispose();
  }

  void _previsualizar(String palabra, String enlace) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vista previa de la pareja'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    palabra.trim(),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ImagenSena(vocab: Vocab(palabra.trim(), sena: enlace.trim())),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Future<void> guardar() async {
    if (guardando) return;
    if (!(_formulario.currentState?.validate() ?? false)) return;
    final vocab = palabras
        .map((entrada) => entrada.$1.text.trim().toLowerCase())
        .toSet();
    if (vocab.length < 5 || vocab.length != palabras.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Agrega al menos cinco palabras distintas.'),
        ),
      );
      return;
    }
    setState(() => guardando = true);
    try {
      final id = widget.leccion?.id;
      await api.request(
        id == null ? 'POST' : 'PUT',
        id == null ? '/api/admin/lessons' : '/api/admin/lessons/$id',
        body: {
          'titulo': titulo.text,
          'intro': intro.text,
          'practica': practica.text.trim(),
          'recurso': recurso.text.trim(),
          'vocab': [
            for (final (palabra, sena) in palabras)
              {'palabra': palabra.text, 'sena': sena.text.trim()},
          ],
        },
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.leccion == null ? 'Crear lección' : 'Editar lección',
        ),
        backgroundColor: kMorado,
      ),
      body: Form(
        key: _formulario,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              validator: _obligatorio,
              controller: titulo,
              decoration: const InputDecoration(labelText: 'Título'),
            ),
            TextFormField(
              validator: _obligatorio,
              controller: intro,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Introducción'),
            ),
            TextFormField(
              validator: _validarEnlace,
              controller: recurso,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Enlace HTTPS de la demostración de LSM',
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: recurso,
              builder: (context, value, _) {
                final enlace = value.text.trim();
                return Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed:
                        enlace.isNotEmpty && _validarEnlace(enlace) == null
                        ? () => abrirRecurso(context, enlace)
                        : null,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Abrir recurso de la lección'),
                  ),
                );
              },
            ),
            TextField(
              controller: practica,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Práctica guiada'),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Agrega al menos cinco palabras distintas. Cada palabra con imagen o animación tendrá una pareja en el Memorama.',
              ),
            ),
            for (final entrada in palabras)
              Padding(
                key: ObjectKey(entrada.$1),
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            validator: _obligatorio,
                            controller: entrada.$1,
                            decoration: const InputDecoration(
                              labelText: 'Palabra',
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Eliminar ejercicio',
                          onPressed: () {
                            setState(() => palabras.remove(entrada));
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              entrada.$1.dispose();
                              entrada.$2.dispose();
                            });
                          },
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    TextFormField(
                      validator: _validarEnlace,
                      controller: entrada.$2,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText:
                            'Enlace directo de la seña (GIF, WebP o foto)',
                      ),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: entrada.$2,
                      builder: (context, value, _) {
                        final enlace = value.text.trim();
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed:
                                enlace.isNotEmpty &&
                                    _validarEnlace(enlace) == null
                                ? () => _previsualizar(entrada.$1.text, enlace)
                                : null,
                            icon: const Icon(Icons.visibility_outlined),
                            label: const Text('Ver pareja de Memorama'),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            TextButton.icon(
              onPressed: palabras.length >= 30
                  ? null
                  : () => setState(
                      () => palabras.add((
                        TextEditingController(),
                        TextEditingController(),
                      )),
                    ),
              icon: const Icon(Icons.add),
              label: const Text('Agregar ejercicio'),
            ),
            FilledButton(
              onPressed: guardando ? null : guardar,
              child: Text(guardando ? 'Guardando…' : 'Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
