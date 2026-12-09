import 'management_action_card.dart';
import '../common/widgets/campus_animations.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../data/repositories/management_repository.dart';

import '../common/theme/campus_theme.dart';
import '../providers/auth_provider.dart';
import 'management_widgets.dart';

class RequirementsScreen extends StatefulWidget {
  const RequirementsScreen({
    super.key,
    required this.clubId,
    required this.clubName,
  });

  final String clubId;
  final String clubName;

  @override
  State<RequirementsScreen> createState() => _RequirementsScreenState();
}

class _RequirementsScreenState extends State<RequirementsScreen> {
  late final ManagementRepository _repo;
  late Future<_RequirementsData> _future;
  late final String? _uid;

  bool _busy = false;

  @override
  void initState() {
    super.initState();

    _uid = context.read<AuthProvider>().uid;

    _repo = ManagementRepository(context.read<ApiClient>());

    _future = _load();
  }

  bool get _sameSession =>
      mounted && _uid != null && context.read<AuthProvider>().uid == _uid;

  void _message(String message) {
    if (!_sameSession) return;

    managementMessage(context, message);
  }

  Future<_RequirementsData> _load() async {
    final results = await Future.wait([
      _repo.requirements(widget.clubId),
      _repo.applications(widget.clubId),
    ]);

    final applications = results[1];

    final active = applications
        .where(
          (item) => [
            'BORRADOR',
            'ENVIADA',
            'PENDIENTE',
            'CORRECCION',
          ].contains(item['estado']),
        )
        .length;

    return _RequirementsData(
      requirements: results[0],
      activeApplications: active,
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

  Future<void> _edit([Map<String, dynamic>? requirement]) async {
    if (_busy || !_sameSession) return;

    setState(() => _busy = true);

    try {
      final changes = await Navigator.of(context).push<Map<String, dynamic>>(
        MaterialPageRoute(
          builder: (_) => _RequirementForm(requirement: requirement),
        ),
      );

      if (!mounted || !_sameSession || changes == null) {
        return;
      }

      if (requirement == null) {
        await _repo.createRequirement(
          clubId: widget.clubId,
          name: changes['nombre'] as String,
          description: changes['descripcion'] as String,
          requiredDocument: changes['obligatorio'] as bool,
        );
      } else {
        await _repo.updateRequirement(
          clubId: widget.clubId,
          requirementId: field(requirement, 'id'),
          changes: changes,
        );
      }

      if (!_sameSession) return;

      _message(
        requirement == null
            ? 'Requisito creado correctamente.'
            : 'Requisito actualizado correctamente.',
      );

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

  Future<void> _toggle(Map<String, dynamic> requirement) async {
    if (_busy || !_sameSession) return;

    final current = requirement['activo'] == true;

    setState(() => _busy = true);

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: CampusTheme.paper,
          title: Text(current ? 'Desactivar requisito' : 'Activar requisito'),
          content: Text(
            '¿Deseas ${current ? 'desactivar' : 'activar'} '
            '${field(requirement, 'nombre')}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );

      if (!mounted || !_sameSession || confirmed != true) {
        return;
      }

      await _repo.setRequirementActive(
        clubId: widget.clubId,
        requirementId: field(requirement, 'id'),
        active: !current,
      );

      _message(current ? 'Requisito desactivado.' : 'Requisito activado.');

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

  Widget _requirementCard(Map<String, dynamic> requirement, bool locked) {
    final active = requirement['activo'] == true;
    final mandatory = requirement['obligatorio'] == true;

    final color = active ? CampusTheme.success : CampusTheme.ink;

    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.description_outlined,
                size: 32,
                color: active ? CampusTheme.blue : CampusTheme.ink,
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
                      mandatory ? 'Obligatorio · PDF' : 'Opcional · PDF',
                      style: CampusTheme.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(field(requirement, 'descripcion'), style: CampusTheme.body),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              active ? 'Activo' : 'Inactivo',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _busy || locked ? null : () => _edit(requirement),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar'),
              ),
              TextButton.icon(
                onPressed: _busy || locked ? null : () => _toggle(requirement),
                icon: Icon(
                  active
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                label: Text(active ? 'Desactivar' : 'Activar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _content(_RequirementsData data) {
    final locked = data.activeApplications > 0;

    final activeCount = data.requirements
        .where((item) => item['activo'] == true)
        .length;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        ManagementHeader(
          label: 'CAMPUS / MI GESTIÓN',
          title: 'Documentos requeridos',
          subtitle: widget.clubName,
        ),
        ManagementCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Documentación de ingreso',
                style: CampusTheme.cardTitle,
              ),
              const SizedBox(height: 8),
              Text(
                '${data.requirements.length} requisitos '
                'registrados · $activeCount activos',
                style: CampusTheme.body,
              ),
              const SizedBox(height: 8),
              const Text(
                'Los aspirantes deberán completar '
                'la documentación obligatoria antes '
                'de enviar su postulación.',
                style: CampusTheme.caption,
              ),
            ],
          ),
        ),
        if (locked)
          ManagementCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lock_outline, color: CampusTheme.error),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Requisitos temporalmente bloqueados',
                        style: CampusTheme.cardTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Existen ${data.activeApplications} '
                  'postulaciones activas. Los requisitos '
                  'no pueden modificarse mientras '
                  'estas solicitudes estén abiertas.',
                  style: CampusTheme.body,
                ),
              ],
            ),
          ),
        ManagementActionCard(
          icon: Icons.add,
          title: 'Agregar documento',
          subtitle: 'Define un documento obligatorio u opcional.',
          primary: true,
          onTap: _busy || locked ? null : () => _edit(),
        ),
        const SizedBox(height: 16),
        if (_busy) const LinearProgressIndicator(color: CampusTheme.blue),
        if (data.requirements.isEmpty)
          const Text('Todavía no existen requisitos.', style: CampusTheme.body),
        for (final requirement in data.requirements)
          _requirementCard(requirement, locked),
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
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<_RequirementsData>(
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

class _RequirementsData {
  const _RequirementsData({
    required this.requirements,
    required this.activeApplications,
  });

  final List<Map<String, dynamic>> requirements;
  final int activeApplications;
}

class _RequirementForm extends StatefulWidget {
  const _RequirementForm({this.requirement});

  final Map<String, dynamic>? requirement;

  @override
  State<_RequirementForm> createState() => _RequirementFormState();
}

class _RequirementFormState extends State<_RequirementForm> {
  final _form = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _description;

  late bool _mandatory;

  @override
  void initState() {
    super.initState();

    _name = TextEditingController(text: field(widget.requirement, 'nombre'));

    _description = TextEditingController(
      text: field(widget.requirement, 'descripcion'),
    );

    _mandatory = widget.requirement?['obligatorio'] != false;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;

    Navigator.of(context).pop(<String, dynamic>{
      'nombre': _name.text.trim(),
      'descripcion': _description.text.trim(),
      'obligatorio': _mandatory,
    });
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.requirement != null;

    return Scaffold(
      backgroundColor: CampusTheme.paper,
      appBar: AppBar(
        backgroundColor: CampusTheme.paper,
        foregroundColor: CampusTheme.ink,
        title: Text(editing ? 'Editar requisito' : 'Agregar documento'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              ManagementHeader(
                label: 'CAMPUS / DOCUMENTACIÓN',
                title: editing ? 'Editar requisito' : 'Agregar documento',
                subtitle: 'Configura la documentación de ingreso.',
              ),
              TextFormField(
                controller: _name,
                maxLength: 150,
                decoration: managementInput('Nombre del requisito'),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'El nombre es obligatorio';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLength: 1000,
                maxLines: 5,
                decoration: managementInput('Descripción del documento'),
              ),
              const SizedBox(height: 12),
              ManagementCard(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Documento obligatorio',
                    style: CampusTheme.cardTitle,
                  ),
                  subtitle: const Text(
                    'Será necesario para enviar '
                    'la postulación.',
                    style: CampusTheme.caption,
                  ),
                  value: _mandatory,
                  onChanged: (value) {
                    setState(() {
                      _mandatory = value;
                    });
                  },
                ),
              ),
              const SizedBox(height: 12),
              const ManagementCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Formato admitido', style: CampusTheme.cardTitle),
                    SizedBox(height: 8),
                    Text(
                      'Documento PDF · Máximo 5 MiB',
                      style: CampusTheme.body,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: CampusTheme.primaryButton,
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
