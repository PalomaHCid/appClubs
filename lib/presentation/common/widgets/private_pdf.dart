import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../providers/auth_provider.dart';

class PrivatePdfButton extends StatefulWidget {
  const PrivatePdfButton({
    super.key,
    required this.applicationId,
    required this.documentId,
    this.enabled = true,
  });
  final String applicationId, documentId;
  final bool enabled;
  @override
  State<PrivatePdfButton> createState() => _PrivatePdfButtonState();
}

class _PrivatePdfButtonState extends State<PrivatePdfButton> {
  bool _busy = false;
  Future<void> _open() async {
    final auth = context.read<AuthProvider>();
    final uid = auth.uid;
    if (_busy || uid == null) return;
    final api = context.read<ApiClient>();
    setState(() => _busy = true);
    Directory? dir;
    var opened = false;
    try {
      final bytes = await api.downloadPrivatePdf(
        '/postulaciones/${Uri.encodeComponent(widget.applicationId)}/documentos/${Uri.encodeComponent(widget.documentId)}',
      );
      if (!mounted || auth.uid != uid) return;
      final cache = await getTemporaryDirectory();
      // Elimina solo las copias temporales antiguas creadas por este componente.
      await for (final entry in cache.list(followLinks: false)) {
        if (entry is Directory &&
            entry.path
                .split(Platform.pathSeparator)
                .last
                .startsWith('clubhub-pdf-')) {
          try {
            if (DateTime.now()
                    .difference((await entry.stat()).modified)
                    .inHours >=
                24) {
              await entry.delete(recursive: true);
            }
          } catch (_) {
            /* Limpieza de caché no crítica. */
          }
        }
      }
      if (!mounted || auth.uid != uid) return;
      final temp = await cache.createTemp('clubhub-pdf-');
      dir = temp;
      final file = await File(
        '${temp.path}${Platform.pathSeparator}documento.pdf',
      ).writeAsBytes(bytes, flush: true);
      if (!mounted || auth.uid != uid) return;
      final result = await OpenFilex.open(file.path, type: 'application/pdf');
      opened = result.type == ResultType.done;
      if (!opened) {
        throw StateError(
          'No se pudo abrir el PDF. Instala un lector compatible.',
        );
      }
    } catch (_) {
      if (mounted && auth.uid == uid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo abrir el documento. Comprueba tu conexión y que tengas un lector PDF.',
            ),
          ),
        );
      }
    } finally {
      if (!opened && dir != null) {
        try {
          await dir.delete(recursive: true);
        } catch (_) {}
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: !widget.enabled || _busy || widget.documentId.isEmpty
        ? null
        : _open,
    icon: const Icon(Icons.picture_as_pdf_outlined),
    label: Text(_busy ? 'Abriendo documento…' : 'Ver PDF'),
  );
}
