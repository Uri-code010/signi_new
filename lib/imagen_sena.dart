import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'content.dart';

class ImagenSena extends StatelessWidget {
  const ImagenSena({
    super.key,
    required this.vocab,
    this.etiqueta,
    this.mostrarFuente = true,
  });
  final Vocab vocab;
  final String? etiqueta;
  final bool mostrarFuente;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(vocab.sena);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return const Text(
        'Esta palabra aún no tiene una demostración individual.',
      );
    }
    final fuente = switch (uri.host) {
      'dif.pueblacapital.gob.mx' => 'DIF de Puebla',
      'biblio.uabcs.mx' => 'Biblioteca UABCS · CC BY-SA 4.0',
      _ => null,
    };
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.network(
            vocab.sena,
            key: ValueKey(vocab.sena),
            semanticLabel: etiqueta ?? 'Seña en LSM de ${vocab.palabra}',
            width: 420,
            height: 290,
            fit: BoxFit.contain,
            webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
            errorBuilder: (_, _, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No se pudo cargar la imagen de la seña.'),
                ),
                if (!mostrarFuente)
                  TextButton(
                    onPressed: () => abrirRecurso(context, vocab.sena),
                    child: const Text('Abrir la animación'),
                  ),
              ],
            ),
          ),
        ),
        if (mostrarFuente)
          TextButton.icon(
            onPressed: () => abrirRecurso(context, vocab.sena),
            icon: const Icon(Icons.open_in_new),
            label: Text(
              fuente == null ? 'Abrir imagen' : 'Abrir imagen · $fuente',
            ),
          ),
      ],
    );
  }
}

Future<void> abrirRecurso(BuildContext context, String recurso) async {
  final uri = Uri.tryParse(recurso);
  if (uri != null &&
      uri.scheme == 'https' &&
      uri.hasAuthority &&
      uri.userInfo.isEmpty) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // Show the same feedback when the platform cannot open the link.
    }
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('No se pudo abrir la demostración.')),
  );
}
