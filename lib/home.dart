import 'package:flutter/material.dart';

import 'api.dart';
import 'content.dart';
import 'lesson.dart';
import 'main.dart' show WelcomeScreen;
import 'memorama.dart';
import 'practica_manos.dart';
import 'progress.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.correo});

  final String correo;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final paginas = [
      _MapaTab(
        correo: widget.correo,
        onPracticar: () => setState(() => _tab = 1),
      ),
      const PracticaManos(),
      const MemoramaScreen(),
      _PerfilTab(correo: widget.correo),
    ];
    return Scaffold(
      backgroundColor: kMorado,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(key: ValueKey(_tab), child: paginas[_tab]),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        indicatorColor: kRosa.withValues(alpha: 0.4),
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.map), label: 'Mapa'),
          NavigationDestination(icon: Icon(Icons.front_hand), label: 'Manos'),
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'Memorama'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Progreso'),
        ],
      ),
    );
  }
}

// ==========================================
// MAPA DE APRENDIZAJE
// ==========================================
class _MapaTab extends StatelessWidget {
  const _MapaTab({required this.correo, required this.onPracticar});
  final String correo;
  final VoidCallback onPracticar;

  Future<void> _abrir(BuildContext context, int index) async {
    if (!progreso.desbloqueada(index)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Completa la lección anterior para desbloquear esta.',
            ),
          ),
        );
      return;
    }
    await Navigator.push(context, rutaAnimada(LessonScreen(index: index)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progreso,
      builder: (context, _) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
            child: Row(
              children: [
                const Icon(Icons.front_hand, color: Colors.white, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '¡Hola, ${correo.split('@').first}! 👋\n'
                    '${progreso.totalCompletadas} de ${lecciones.length} lecciones completadas.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: onPracticar,
            icon: const Icon(Icons.front_hand, color: Colors.white),
            label: const Text(
              'Practicar números con las manos',
              style: TextStyle(color: Colors.white),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 24),
              itemCount: lecciones.length,
              itemBuilder: (context, index) {
                final leccion = lecciones[index];
                final izquierda = index.isEven;
                final lista = progreso.completada(index);
                final abierta = progreso.desbloqueada(index);
                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 400 + index * 150),
                  curve: Curves.easeOutBack,
                  builder: (_, v, child) => Opacity(
                    opacity: v.clamp(0.0, 1.0),
                    child: Transform.scale(scale: v, child: child),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: izquierda
                          ? MainAxisAlignment.start
                          : MainAxisAlignment.end,
                      children: [
                        SizedBox(width: izquierda ? 40 : 0),
                        GestureDetector(
                          onTap: () => _abrir(context, index),
                          child: Column(
                            children: [
                              CircleAvatar(
                                radius: 32,
                                backgroundColor: lista
                                    ? Colors.green
                                    : abierta
                                    ? kRosa
                                    : Colors.white.withValues(alpha: 0.4),
                                child: Icon(
                                  lista
                                      ? Icons.check
                                      : abierta
                                      ? leccion.icono
                                      : Icons.lock,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                leccion.titulo,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (lista)
                                Row(
                                  children: [
                                    for (var s = 1; s <= 3; s++)
                                      Icon(
                                        s <= progreso.estrellas(index)
                                            ? Icons.star
                                            : Icons.star_border,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        SizedBox(width: izquierda ? 0 : 40),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// PROGRESO / PERFIL
// ==========================================
class _PerfilTab extends StatelessWidget {
  const _PerfilTab({required this.correo});
  final String correo;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progreso,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.account_circle, size: 80, color: Colors.white),
          Text(
            correo,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Lecciones: ${progreso.totalCompletadas}/${lecciones.length}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Estrellas: ${progreso.totalEstrellas}/${lecciones.length * 3}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Mejor memorama: ${progreso.mejorMemorama == 0 ? '-' : '${progreso.mejorMemorama} intentos'}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kRosa,
              padding: const EdgeInsets.all(16),
            ),
            onPressed: () async {
              try {
                await progreso.cerrarSesion();
              } on ApiException catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(error.message)));
              }
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                rutaAnimada(const WelcomeScreen()),
                (_) => false,
              );
            },
            child: const Text('Cerrar sesión'),
          ),
          TextButton(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Reiniciar progreso'),
                  content: const Text('Se borrarán tus lecciones y récords.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancelar'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Borrar'),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                try {
                  await progreso.reiniciar();
                } on ApiException catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(error.message)));
                  }
                }
              }
            },
            child: const Text(
              'Reiniciar progreso',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
