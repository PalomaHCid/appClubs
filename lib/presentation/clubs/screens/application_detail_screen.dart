import '../../common/widgets/private_pdf.dart';
import '../../common/widgets/campus_animations.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/network/api_exception.dart';
import '../../../data/models/postulacion_model.dart';
import '../../../data/repositories/postulaciones_repository.dart';

import '../../common/theme/campus_theme.dart';
import '../../management/management_widgets.dart';
import '../../providers/auth_provider.dart';
import '../widgets/postulacion_status.dart';

class ApplicationDetailScreen extends StatefulWidget {
  const ApplicationDetailScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  State<ApplicationDetailScreen> createState() =>
      _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState extends State<ApplicationDetailScreen> {
  late final PostulacionesRepository _repository;
  late Future<_ApplicationData> _future;

  bool _busy = false;

  static const int _maxFileSize = 5 * 1024 * 1024;

  @override
  void initState() {
    super.initState();
    _repository = context.read<PostulacionesRepository>();
    _future = _load();
  }

  Future<_ApplicationData> _load() async {
    final application = await _repository.fetchDetail(widget.applicationId);

    final requirements = application.isResolved
        ? <Map<String, dynamic>>[]
        : await _repository.fetchRequirements(application.clubId);

    return _ApplicationData(
      application: application,
      requirements: requirements,
    );
  }

  Future<void> _refresh() async {
    if (!mounted) return;

    final next = _load();

    setState(() {
      _future = next;
    });

    try {
      await next;
    } catch (_) {
      // FutureBuilder presenta el error.
    }
  }

  bool _sameSession(String? uid) {
    return mounted && uid != null && context.read<AuthProvider>().uid == uid;
  }

  void _message(String message, String? uid) {
    if (!mounted || !_sameSession(uid)) return;

    managementMessage(context, message);
  }

  Map<String, dynamic>? _documentFor(
    PostulacionModel application,
    String requirementId,
  ) {
    for (final document in application.latestDocuments) {
      if (document['requisitoId'] == requirementId) {
        return document;
      }
    }

    return null;
  }

  bool _canUpload(
    PostulacionModel application,
    Map<String, dynamic>? document,
  ) {
    if (application.isDraft) {
      return true;
    }

    return application.isCorrection && document?['estado'] == 'RECHAZADO';
  }

  bool _canSend(_ApplicationData data) {
    if (!data.application.canSubmit) {
      return false;
    }

    for (final requirement in data.requirements) {
      if (requirement['obligatorio'] != true) {
        continue;
      }

      final document = _documentFor(
        data.application,
        requirement['id'].toString(),
      );

      if (document == null) {
        return false;
      }
    }

    return !data.application.latestDocuments.any(
      (document) => document['estado'] == 'RECHAZADO',
    );
  }

  int _requiredCount(_ApplicationData data) {
    return data.requirements
        .where((requirement) => requirement['obligatorio'] == true)
        .length;
  }

  int _completedCount(_ApplicationData data) {
    return data.requirements.where((requirement) {
      if (requirement['obligatorio'] != true) {
        return false;
      }

      final document = _documentFor(
        data.application,
        requirement['id'].toString(),
      );

      return document != null && document['estado'] != 'RECHAZADO';
    }).length;
  }

  Future<void> _upload(String requirementId) async {
    if (_busy) return;

    final uid = context.read<AuthProvider>().uid;

    if (uid == null) return;

    setState(() => _busy = true);

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (!mounted || !_sameSession(uid) || file == null) {
        return;
      }

      if (!file.name.toLowerCase().endsWith('.pdf')) {
        _message('Selecciona un archivo PDF.', uid);
        return;
      }

      final size = await file.length();

      if (!mounted || !_sameSession(uid)) return;

      if (size == null || size <= 0) {
        _message('No se pudo determinar el tamaño del archivo.', uid);
        return;
      }

      if (size > _maxFileSize) {
        _message('El documento no debe superar los 5 MiB.', uid);
        return;
      }

      final bytes = await file.readAsBytes();

      if (!mounted || !_sameSession(uid)) return;

      if (bytes.isEmpty) {
        _message('No se pudo leer el archivo seleccionado.', uid);
        return;
      }

      if (bytes.length > _maxFileSize) {
        _message('El documento no debe superar los 5 MiB.', uid);
        return;
      }

      if (bytes.length < 5 || String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        _message('El archivo no tiene una firma PDF válida.', uid);
        return;
      }

      await _repository.uploadDocument(
        applicationId: widget.applicationId,
        requirementId: requirementId,
        bytes: bytes,
        filename: file.name,
      );

      if (!mounted || !_sameSession(uid)) return;

      _message('Documento cargado correctamente.', uid);

      await _refresh();
    } catch (error) {
      _message(ApiException.from(error).fullMessage, uid);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _send() async {
    if (_busy) return;

    final uid = context.read<AuthProvider>().uid;

    if (uid == null) return;

    setState(() => _busy = true);

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: CampusTheme.paper,
          title: const Text('Enviar solicitud'),
          content: const Text(
            'El responsable revisará tus documentos. '
            'No podrás modificarlos mientras '
            'la solicitud esté en revisión.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: CampusTheme.primaryButton,
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Enviar'),
            ),
          ],
        ),
      );

      if (!mounted || !_sameSession(uid) || confirmed != true) {
        return;
      }

      await _repository.sendApplication(widget.applicationId);

      if (!mounted || !_sameSession(uid)) return;

      _message('Postulación enviada correctamente.', uid);

      await _refresh();
    } catch (error) {
      _message(ApiException.from(error).fullMessage, uid);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String _documentLabel(String? status) {
    return switch (status) {
      'PENDIENTE' => 'Pendiente de revisión',
      'APROBADO' => 'Aprobado',
      'RECHAZADO' => 'Rechazado',
      _ => 'Pendiente de adjuntar',
    };
  }

  Color _documentColor(String? status) {
    return switch (status) {
      'APROBADO' => CampusTheme.success,
      'RECHAZADO' => CampusTheme.error,
      _ => CampusTheme.blue,
    };
  }

  String _formatDate(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();

    if (date == null) return '';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year} $hour:$minute';
  }

  String _stateLabel(String status) {
    return switch (status) {
      'BORRADOR' => 'Borrador creado',
      'ENVIADA' => 'Solicitud enviada',
      'PENDIENTE' => 'Solicitud en revisión',
      'CORRECCION' => 'Correcciones solicitadas',
      'APROBADA' => 'Solicitud aprobada',
      'RECHAZADA' => 'Solicitud rechazada',
      _ => status,
    };
  }

  Widget _requirementCard(
    _ApplicationData data,
    Map<String, dynamic> requirement,
  ) {
    final id = requirement['id'].toString();

    final document = _documentFor(data.application, id);

    final status = document?['estado']?.toString();
    final color = _documentColor(status);

    final observation = document?['observacion']?.toString() ?? '';

    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.picture_as_pdf_outlined,
                color: CampusTheme.blue,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      field(requirement, 'nombre'),
                      style: CampusTheme.cardTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      requirement['obligatorio'] == true
                          ? 'Obligatorio · PDF'
                          : 'Opcional · PDF',
                      style: CampusTheme.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (field(requirement, 'descripcion').isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(field(requirement, 'descripcion'), style: CampusTheme.body),
          ],
          const SizedBox(height: 12),
          Text(
            _documentLabel(status),
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          if (document != null) ...[
            const SizedBox(height: 8),
            Text(field(document, 'nombreArchivo'), style: CampusTheme.body),
            const SizedBox(height: 8),
            PrivatePdfButton(
              applicationId: data.application.id,
              documentId: field(document, 'id'),
              enabled: !_busy,
            ),
            Text(
              'Versión ${document['version'] ?? 1}',
              style: CampusTheme.caption,
            ),
          ],
          if (observation.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Observación: $observation', style: TextStyle(color: color)),
          ],
          if (_canUpload(data.application, document)) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _upload(id),
              icon: const Icon(Icons.upload_file),
              label: Text(
                document == null ? 'Adjuntar PDF' : 'Cambiar archivo',
              ),
            ),
            const SizedBox(height: 4),
            const Text('Tamaño máximo: 5 MiB.', style: CampusTheme.caption),
          ],
        ],
      ),
    );
  }

  Widget _history(PostulacionModel application) {
    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Historial de la solicitud', style: CampusTheme.cardTitle),
          const SizedBox(height: 12),
          if (application.history.isEmpty)
            const Text(
              'No hay movimientos registrados.',
              style: CampusTheme.body,
            ),
          for (final item in application.history)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.history_rounded,
                color: CampusTheme.blue,
              ),
              title: Text(
                _stateLabel(field(item, 'estadoNuevo')),
                style: CampusTheme.body,
              ),
              subtitle: Text(
                [
                  _formatDate(item['fecha']),
                  field(item, 'observacion'),
                ].where((value) => value.isNotEmpty).join('\n'),
                style: CampusTheme.caption,
              ),
            ),
        ],
      ),
    );
  }

  Widget _historicalDocuments(PostulacionModel application) {
    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Historial documental', style: CampusTheme.cardTitle),
          const SizedBox(height: 8),
          const Text(
            'Esta solicitud ya fue resuelta. Los requisitos actuales del club no modifican este historial.',
            style: CampusTheme.caption,
          ),
          if (application.documents.isEmpty)
            const Text(
              'No se adjuntaron documentos en esta solicitud.',
              style: CampusTheme.body,
            ),
          for (final document in application.documents) ...[
            const Divider(),
            Text(field(document, 'nombreArchivo'), style: CampusTheme.body),
            Text(
              'Versión ${document['version'] ?? 1} · ${_documentLabel(document['estado']?.toString())}',
              style: CampusTheme.caption,
            ),
            if (field(document, 'observacion').isNotEmpty)
              Text(field(document, 'observacion'), style: CampusTheme.body),
            PrivatePdfButton(
              applicationId: application.id,
              documentId: field(document, 'id'),
              enabled: !_busy,
            ),
          ],
        ],
      ),
    );
  }

  Widget _content(_ApplicationData data) {
    final application = data.application;
    final required = _requiredCount(data);
    final completed = _completedCount(data);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        ManagementHeader(
          label: 'COMUNIDAD / SOLICITUDES',
          title: 'Mi solicitud de ingreso',
          subtitle: application.clubName,
        ),
        PostulacionStatus(application: application),
        const SizedBox(height: 12),
        Text(application.description, style: CampusTheme.body),
        if (_busy) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(color: CampusTheme.blue),
        ],
        if (application.observation?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 16),
          ManagementCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Observaciones del responsable',
                  style: CampusTheme.cardTitle,
                ),
                const SizedBox(height: 8),
                Text(application.observation!, style: CampusTheme.body),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        if (application.isResolved)
          _historicalDocuments(application)
        else ...[
          ManagementCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Documentos requeridos',
                  style: CampusTheme.cardTitle,
                ),
                const SizedBox(height: 8),
                Text(
                  '$completed de $required '
                  'documentos obligatorios',
                  style: CampusTheme.caption,
                ),
                const SizedBox(height: 12),
                CampusAnimatedProgress(
                  value: required == 0 ? 1.0 : completed / required,
                  color: CampusTheme.blue,
                ),
              ],
            ),
          ),
          if (data.requirements.isEmpty)
            const Text(
              'Este club no tiene requisitos activos.',
              style: CampusTheme.body,
            ),
          for (final requirement in data.requirements)
            _requirementCard(data, requirement),
        ],
        if (application.canSubmit) ...[
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: CampusTheme.primaryButton,
            onPressed: _busy || !_canSend(data) ? null : _send,
            icon: const Icon(Icons.send_rounded),
            label: Text(
              application.isCorrection
                  ? 'Reenviar solicitud'
                  : 'Enviar solicitud',
            ),
          ),
          if (!_canSend(data))
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Completa los documentos obligatorios '
                'y corrige los rechazados.',
                textAlign: TextAlign.center,
                style: CampusTheme.caption,
              ),
            ),
        ],
        const SizedBox(height: 24),
        _history(application),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CampusTheme.paper,
      appBar: AppBar(
        backgroundColor: CampusTheme.paper,
        foregroundColor: CampusTheme.ink,
        title: const Text('clubhub.', style: CampusTheme.logo),
        actions: [
          IconButton(
            onPressed: _busy ? null : _refresh,
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<_ApplicationData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: CampusTheme.blue),
              );
            }

            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: ManagementError(error: snapshot.error!, retry: _refresh),
              );
            }

            return RefreshIndicator(
              color: CampusTheme.blue,
              onRefresh: () async {
                if (!_busy) {
                  await _refresh();
                }
              },
              child: CampusEntrance(child: _content(snapshot.requireData)),
            );
          },
        ),
      ),
    );
  }
}

class _ApplicationData {
  const _ApplicationData({
    required this.application,
    required this.requirements,
  });

  final PostulacionModel application;
  final List<Map<String, dynamic>> requirements;
}
