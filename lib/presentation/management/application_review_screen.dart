import '../common/widgets/private_pdf.dart';
import 'management_action_card.dart';
import '../common/widgets/campus_animations.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/postulacion_model.dart';
import '../../data/repositories/management_repository.dart';

import '../clubs/widgets/postulacion_status.dart';
import '../common/theme/campus_theme.dart';
import '../providers/auth_provider.dart';

import 'management_widgets.dart';

class ApplicationReviewScreen extends StatefulWidget {
  const ApplicationReviewScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  State<ApplicationReviewScreen> createState() =>
      _ApplicationReviewScreenState();
}

class _ReviewData {
  const _ReviewData({
    required this.application,
    required this.user,
    required this.requirements,
  });

  final PostulacionModel application;
  final Map<String, dynamic>? user;
  final List<Map<String, dynamic>> requirements;
}

class _ApplicationReviewScreenState extends State<ApplicationReviewScreen> {
  late final ManagementRepository _repo;
  late final String? _uid;
  late Future<_ReviewData> _future;

  bool _busy = false;

  @override
  void initState() {
    super.initState();

    _repo = ManagementRepository(context.read<ApiClient>());

    _uid = context.read<AuthProvider>().uid;

    _future = _load();
  }

  bool get _sameSession =>
      mounted && _uid != null && context.read<AuthProvider>().uid == _uid;

  void _message(String message) {
    if (!_sameSession) return;

    managementMessage(context, message);
  }

  Future<_ReviewData> _load() async {
    final row = await _repo.applicationDetail(widget.applicationId);

    final application = PostulacionModel.fromApi(row);

    final requirements = application.isResolved
        ? <Map<String, dynamic>>[]
        : await _repo.requirements(application.clubId);

    return _ReviewData(
      application: application,
      user: nested(row, 'usuario'),
      requirements: requirements,
    );
  }

  Future<void> _refresh() async {
    if (!_sameSession) return;

    final next = _load();

    setState(() {
      _future = next;
    });

    try {
      await next;
    } catch (_) {
      // FutureBuilder muestra el error.
    }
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

  String _documentLabel(String status) {
    return switch (status) {
      'APROBADO' => 'Aprobado',
      'RECHAZADO' => 'Rechazado',
      'PENDIENTE' => 'Pendiente de revisión',
      _ => status,
    };
  }

  Color _documentColor(String status) {
    return switch (status) {
      'APROBADO' => CampusTheme.success,
      'RECHAZADO' => CampusTheme.error,
      _ => CampusTheme.blue,
    };
  }

  Map<String, dynamic>? _requirementFor(
    _ReviewData data,
    String requirementId,
  ) {
    for (final requirement in data.requirements) {
      if (field(requirement, 'id') == requirementId) {
        return requirement;
      }
    }

    return null;
  }

  Map<String, dynamic>? _currentDocument(
    _ReviewData data,
    String requirementId,
  ) {
    for (final document in data.application.latestDocuments) {
      if (field(document, 'requisitoId') == requirementId) {
        return document;
      }
    }

    return null;
  }

  bool _canApprove(_ReviewData data) {
    if (!data.application.isUnderReview) {
      return false;
    }

    for (final requirement in data.requirements) {
      if (requirement['activo'] != true || requirement['obligatorio'] != true) {
        continue;
      }

      final document = _currentDocument(data, field(requirement, 'id'));

      if (document == null || document['estado'] != 'APROBADO') {
        return false;
      }
    }

    return data.application.latestDocuments.every(
      (document) => document['estado'] == 'APROBADO',
    );
  }

  bool _canRequestCorrection(_ReviewData data) {
    return data.application.isUnderReview &&
        data.application.latestDocuments.any(
          (document) => document['estado'] == 'RECHAZADO',
        );
  }

  Future<String?> _askObservation({
    required String title,
    required String label,
    required bool requiredText,
    String initialText = '',
    String actionLabel = 'Guardar',
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _ObservationDialog(
        title: title,
        label: label,
        requiredText: requiredText,
        initialText: initialText,
        actionLabel: actionLabel,
      ),
    );
  }

  Future<void> _saveGeneralObservation(PostulacionModel application) async {
    if (_busy || !_sameSession || !application.isUnderReview) {
      return;
    }

    setState(() => _busy = true);

    try {
      final observation = await _askObservation(
        title: 'Comentarios del responsable',
        label: 'Observación para el aspirante',
        requiredText: true,
        initialText: application.observation ?? '',
      );

      if (!_sameSession || observation == null) {
        return;
      }

      await _repo.saveObservation(
        applicationId: application.id,
        observation: observation,
      );

      _message('Observación registrada correctamente.');

      await _refresh();
    } catch (error) {
      _message(ApiException.from(error).fullMessage);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _reviewDocument(
    _ReviewData data,
    Map<String, dynamic> document,
    String status,
  ) async {
    if (_busy ||
        !_sameSession ||
        !data.application.isUnderReview ||
        document['estado'] != 'PENDIENTE') {
      return;
    }

    final rejecting = status == 'RECHAZADO';

    setState(() => _busy = true);

    try {
      final observation = await _askObservation(
        title: rejecting ? 'Rechazar documento' : 'Aprobar documento',
        label: rejecting ? 'Motivo del rechazo' : 'Observación (opcional)',
        requiredText: rejecting,
        actionLabel: rejecting ? 'Rechazar' : 'Aprobar',
      );

      if (!_sameSession || observation == null) {
        return;
      }

      await _repo.reviewDocument(
        applicationId: data.application.id,
        documentId: field(document, 'id'),
        status: status,
        observation: observation,
      );

      _message(rejecting ? 'Documento rechazado.' : 'Documento aprobado.');

      await _refresh();
    } catch (error) {
      _message(ApiException.from(error).fullMessage);

      await _refresh();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _resolve(_ReviewData data, String status) async {
    if (_busy || !_sameSession || !data.application.isUnderReview) {
      return;
    }

    if (status == 'APROBADA' && !_canApprove(data)) {
      return;
    }

    if (status == 'CORRECCION' && !_canRequestCorrection(data)) {
      return;
    }

    setState(() => _busy = true);

    try {
      final title = switch (status) {
        'APROBADA' => 'Aceptar solicitud',
        'RECHAZADA' => 'Rechazar solicitud',
        _ => 'Pedir correcciones',
      };

      final label = switch (status) {
        'APROBADA' => 'Observación final (opcional)',
        'RECHAZADA' => 'Motivo del rechazo',
        _ => 'Indicaciones para corregir documentos',
      };

      final observation = await _askObservation(
        title: title,
        label: label,
        requiredText: status != 'APROBADA',
        actionLabel: switch (status) {
          'APROBADA' => 'Aprobar e inscribir',
          'RECHAZADA' => 'Rechazar',
          _ => 'Pedir correcciones',
        },
      );

      if (!_sameSession || observation == null) {
        return;
      }

      await _repo.resolveApplication(
        applicationId: data.application.id,
        status: status,
        observation: observation,
      );

      _message(switch (status) {
        'APROBADA' =>
          'Postulación aprobada. '
              'El estudiante quedó inscrito.',
        'RECHAZADA' => 'Postulación rechazada.',
        _ => 'Correcciones solicitadas correctamente.',
      });

      await _refresh();
    } catch (error) {
      _message(ApiException.from(error).fullMessage);

      await _refresh();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _studentCard(_ReviewData data) {
    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Datos del aspirante', style: CampusTheme.cardTitle),
          const SizedBox(height: 12),
          Text(personName(data.user), style: CampusTheme.sectionTitle),
          const SizedBox(height: 8),
          Text(
            'Boleta: ${field(data.user, 'boleta')}',
            style: CampusTheme.body,
          ),
          if (field(data.user, 'correoInstitucional').isNotEmpty)
            Text(
              field(data.user, 'correoInstitucional'),
              style: CampusTheme.body,
            ),
          const SizedBox(height: 12),
          PostulacionStatus(application: data.application),
          if (data.application.submittedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Fecha de envío: '
              '${_formatDate(data.application.submittedAt)}',
              style: CampusTheme.caption,
            ),
          ],
        ],
      ),
    );
  }

  Widget _summary(_ReviewData data) {
    final documents = data.application.latestDocuments;

    final mandatory = data.requirements
        .where((item) => item['activo'] == true && item['obligatorio'] == true)
        .toList();

    final approved = mandatory.where((item) {
      final document = _currentDocument(data, field(item, 'id'));

      return document?['estado'] == 'APROBADO';
    }).length;

    final pending = documents
        .where((item) => item['estado'] == 'PENDIENTE')
        .length;

    final rejected = documents
        .where((item) => item['estado'] == 'RECHAZADO')
        .length;

    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Progreso de revisión', style: CampusTheme.cardTitle),
          const SizedBox(height: 8),
          Text(
            '$approved de ${mandatory.length} '
            'documentos obligatorios aprobados',
            style: CampusTheme.body,
          ),
          const SizedBox(height: 12),
          CampusAnimatedProgress(
            value: mandatory.isEmpty ? 1.0 : approved / mandatory.length,
            color: CampusTheme.success,
          ),
          const SizedBox(height: 12),
          Text(
            '$pending pendientes · '
            '$rejected rechazados',
            style: CampusTheme.caption,
          ),
        ],
      ),
    );
  }

  Widget _documentCard(_ReviewData data, Map<String, dynamic> document) {
    final requirement = _requirementFor(data, field(document, 'requisitoId'));

    final status = field(document, 'estado');
    final color = _documentColor(status);

    final versions = data.application.documents
        .where((item) => item['requisitoId'] == document['requisitoId'])
        .toList();

    versions.sort(
      (a, b) =>
          ((b['version'] as num?) ?? 0).compareTo((a['version'] as num?) ?? 0),
    );

    final canReview = data.application.isUnderReview && status == 'PENDIENTE';

    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.picture_as_pdf_outlined,
                size: 32,
                color: CampusTheme.blue,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      requirement == null
                          ? 'Documento adjunto'
                          : field(requirement, 'nombre'),
                      style: CampusTheme.cardTitle,
                    ),
                    Text(
                      field(document, 'nombreArchivo'),
                      style: CampusTheme.body,
                    ),
                    Text(
                      'Versión ${document['version'] ?? 1}',
                      style: CampusTheme.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _documentLabel(status),
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
          if (field(document, 'observacion').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Observación: '
              '${field(document, 'observacion')}',
              style: CampusTheme.body,
            ),
          ],
          const SizedBox(height: 12),
          PrivatePdfButton(
            applicationId: data.application.id,
            documentId: field(document, 'id'),
            enabled: !_busy,
          ),
          if (canReview) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  style: CampusTheme.primaryButton,
                  onPressed: _busy
                      ? null
                      : () => _reviewDocument(data, document, 'APROBADO'),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Aprobar'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _reviewDocument(data, document, 'RECHAZADO'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: CampusTheme.error,
                  ),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Rechazar'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            title: Text(
              'Historial de versiones (${versions.length})',
              style: CampusTheme.body,
            ),
            children: [for (final version in versions) _versionCard(version)],
          ),
        ],
      ),
    );
  }

  Widget _versionCard(Map<String, dynamic> version) {
    final status = field(version, 'estado');
    final reviews = version['revisiones'];

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          Text(
            'Versión ${version['version'] ?? 1}',
            style: CampusTheme.cardTitle,
          ),
          const SizedBox(height: 4),
          Text(field(version, 'nombreArchivo'), style: CampusTheme.body),
          Text(
            _documentLabel(status),
            style: TextStyle(color: _documentColor(status)),
          ),
          Text(_formatDate(version['fechaEnvio']), style: CampusTheme.caption),
          if (field(version, 'observacion').isNotEmpty)
            Text(field(version, 'observacion'), style: CampusTheme.body),
          if (reviews is List)
            for (final review in reviews)
              if (review is Map<String, dynamic>)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    [
                      _documentLabel(field(review, 'estadoNuevo')),
                      _formatDate(review['fechaRevision']),
                      field(review, 'observacion'),
                    ].where((value) => value.isNotEmpty).join(' · '),
                    style: CampusTheme.caption,
                  ),
                ),
        ],
      ),
    );
  }

  Widget _missingRequirements(_ReviewData data) {
    final missing = data.requirements
        .where(
          (requirement) =>
              requirement['activo'] == true &&
              _currentDocument(data, field(requirement, 'id')) == null,
        )
        .toList();

    if (missing.isEmpty) {
      return const SizedBox.shrink();
    }

    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Documentos faltantes', style: CampusTheme.cardTitle),
          const SizedBox(height: 8),
          for (final requirement in missing)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.description_outlined,
                color: CampusTheme.blue,
              ),
              title: Text(
                field(requirement, 'nombre'),
                style: CampusTheme.body,
              ),
              subtitle: Text(
                requirement['obligatorio'] == true ? 'Obligatorio' : 'Opcional',
                style: CampusTheme.caption,
              ),
            ),
        ],
      ),
    );
  }

  Widget _observations(_ReviewData data) {
    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Comentarios del responsable',
            style: CampusTheme.cardTitle,
          ),
          const SizedBox(height: 8),
          Text(
            data.application.observation?.trim().isNotEmpty == true
                ? data.application.observation!
                : 'No hay observaciones registradas.',
            style: CampusTheme.body,
          ),
          if (data.application.isUnderReview) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => _saveGeneralObservation(data.application),
              icon: const Icon(Icons.edit_note_outlined),
              label: const Text('Registrar observación'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _resolution(_ReviewData data) {
    if (!data.application.isUnderReview) {
      return ManagementCard(
        child: Text(
          data.application.isDraft
              ? 'El estudiante todavía no ha enviado '
                    'su postulación.'
              : data.application.isCorrection
              ? 'Esperando las correcciones '
                    'del estudiante.'
              : 'La postulación ya fue resuelta.',
          style: CampusTheme.body,
        ),
      );
    }

    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Decisión de ingreso', style: CampusTheme.cardTitle),
          const SizedBox(height: 12),
          const Text(
            'La aprobación definitiva registra '
            'al estudiante como integrante del club.',
            style: CampusTheme.body,
          ),
          const SizedBox(height: 16),
          ManagementActionCard(
            icon: Icons.how_to_reg,
            title: 'Aceptar solicitud',
            subtitle: 'Inscribe al estudiante cuando todos sus documentos estén aprobados.',
            primary: true,
            onTap: _busy || !_canApprove(data)
                ? null
                : () => _resolve(data, 'APROBADA'),
          ),
          const SizedBox(height: 8),
          ManagementActionCard(
            icon: Icons.assignment_late_outlined,
            title: 'Pedir correcciones',
            subtitle:
                'Devuelve la solicitud para corregir documentos rechazados.',
            onTap: _busy || !_canRequestCorrection(data)
                ? null
                : () => _resolve(data, 'CORRECCION'),
          ),
          const SizedBox(height: 8),
          ManagementActionCard(
            icon: Icons.cancel_outlined,
            title: 'Rechazar solicitud',
            subtitle: 'Finaliza la solicitud indicando el motivo.',
            destructive: true,
            onTap: _busy ? null : () => _resolve(data, 'RECHAZADA'),
          ),
          if (!_canApprove(data))
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Para aprobar la solicitud, todos '
                'los documentos obligatorios deben '
                'estar aprobados y no debe haber '
                'documentos vigentes pendientes '
                'o rechazados.',
                style: CampusTheme.caption,
              ),
            ),
        ],
      ),
    );
  }

  Widget _history(_ReviewData data) {
    final history = data.application.history;

    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Historial de la postulación',
            style: CampusTheme.cardTitle,
          ),
          const SizedBox(height: 8),
          if (history.isEmpty)
            const Text(
              'No hay movimientos registrados.',
              style: CampusTheme.body,
            ),
          for (final item in history)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.history_rounded,
                color: CampusTheme.blue,
              ),
              title: Text(
                field(item, 'estadoAnterior') == field(item, 'estadoNuevo')
                    ? 'Actualización'
                    : '${field(item, 'estadoAnterior')}'
                          ' → ${field(item, 'estadoNuevo')}',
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

  Widget _content(_ReviewData data) {
    final documents = data.application.latestDocuments;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        ManagementHeader(
          label: 'CAMPUS / MI GESTIÓN',
          title: 'Revisar solicitud',
          subtitle: data.application.clubName,
        ),
        if (_busy) ...[
          const LinearProgressIndicator(color: CampusTheme.blue),
          const SizedBox(height: 12),
        ],
        _studentCard(data),
        if (!data.application.isResolved) _summary(data),
        _observations(data),
        const SizedBox(height: 12),
        const Text(
          'Documentos del estudiante',
          style: CampusTheme.sectionTitle,
        ),
        const SizedBox(height: 12),
        if (documents.isEmpty)
          const ManagementCard(
            child: Text(
              'Todavía no hay documentos adjuntos.',
              style: CampusTheme.body,
            ),
          ),
        if (!data.application.isResolved) _missingRequirements(data),
        for (final document in documents) _documentCard(data, document),
        const SizedBox(height: 16),
        _resolution(data),
        const SizedBox(height: 16),
        _history(data),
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
            tooltip: 'Actualizar',
            onPressed: _busy ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<_ReviewData>(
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

class _ObservationDialog extends StatefulWidget {
  const _ObservationDialog({
    required this.title,
    required this.label,
    required this.requiredText,
    required this.initialText,
    required this.actionLabel,
  });

  final String title;
  final String label;
  final bool requiredText;
  final String initialText;
  final String actionLabel;

  @override
  State<_ObservationDialog> createState() => _ObservationDialogState();
}

class _ObservationDialogState extends State<_ObservationDialog> {
  final _form = GlobalKey<FormState>();

  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: CampusTheme.paper,
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: TextFormField(
            controller: _controller,
            maxLength: 1000,
            maxLines: 5,
            decoration: managementInput(widget.label),
            validator: (value) {
              if (widget.requiredText && (value ?? '').trim().isEmpty) {
                return 'Escribe una observación';
              }

              return null;
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: CampusTheme.primaryButton,
          onPressed: () {
            if (!_form.currentState!.validate()) {
              return;
            }

            Navigator.pop(context, _controller.text.trim());
          },
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}
