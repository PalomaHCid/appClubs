import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/postulacion_model.dart';
import '../../data/repositories/management_repository.dart';
import '../clubs/widgets/postulacion_status.dart';
import '../common/theme/campus_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/clubs_provider.dart';
import 'management_widgets.dart';
import 'extras_screen.dart';

class ManagerScreen extends StatefulWidget {
  const ManagerScreen({super.key});
  @override
  State<ManagerScreen> createState() => _ManagerScreenState();
}
class _ManagerData {
  const _ManagerData(this.club, this.applications, this.members);
  final Map<String, dynamic>? club;
  final List<Map<String, dynamic>> applications, members;
}
class _ManagerScreenState extends State<ManagerScreen> {
  late final ManagementRepository _repo;
  late final String? _uid;
  late Future<_ManagerData> _future;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _repo = ManagementRepository(context.read<ApiClient>());
    _uid = context.read<AuthProvider>().uid;
    _future = _load();
  }
  Future<_ManagerData> _load() async {
    final clubs = await _repo.clubs();
    Map<String, dynamic>? club;
    for (final c in clubs) {
      if (_uid != null && field(nested(c, 'responsable'), 'id') == _uid) { club = c; break; }
    }
    if (club == null) return const _ManagerData(null, [], []);
    final id = field(club, 'id');
    final lists = await Future.wait([_repo.applications(id), _repo.members(id)]);
    return _ManagerData(club, lists[0], lists[1]);
  }
  Future<void> _refresh() async {
    if (!mounted) return;
    final next = _load();
    setState(() {
      _future = next;
    });
    try { await next; } catch (_) { /* FutureBuilder muestra el error. */ }
  }

Future<void> _act(
  PostulacionModel application,
  String action,
) async {
  if (_busy) return;

  String? reason;

  if (action == 'rechazar') {
    reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectDialog(),
    );

    if (reason == null || !mounted) return;
  } else if (action == 'aprobar') {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aprobar solicitud'),
        content: const Text(
          'El alumno quedará inscrito oficialmente '
          'en tu club. ¿Confirmas?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Aprobar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
  }

  if (!mounted || _busy) return;

  setState(() => _busy = true);

  try {
    // Ejecutar la operación principal.
    try {
      await _repo.review(
        application.id,
        action,
        reason: reason,
      );
    } catch (e, stack) {
      debugPrint('Error al resolver solicitud: $e');
      debugPrintStack(stackTrace: stack);

      if (mounted) {
        managementMessage(
          context,
          ApiException.from(e).fullMessage,
        );
      }
      return;
    }

    if (!mounted) return;

    // Actualizar las solicitudes e integrantes.
    await _refresh();

    if (!mounted) return;

    // Actualizar el catálogo de forma independiente.
    try {
      await context.read<ClubsProvider>().refresh();
    } catch (e, stack) {
      debugPrint('Error al actualizar catálogo: $e');
      debugPrintStack(stackTrace: stack);
    }

    if (!mounted) return;

    final message = switch (action) {
      'aprobar' => 'Estudiante inscrito correctamente.',
      'rechazar' => 'Solicitud rechazada correctamente.',
      _ => 'Solicitud marcada en revisión.',
    };

    managementMessage(context, message);
  } finally {
    if (mounted) {
      setState(() => _busy = false);
    }
  }
}


  Widget _application(Map<String, dynamic> row) {
    final a = PostulacionModel.fromApi(row);
    final user = nested(row, 'usuario');
    final open = a.status == 'ENVIADA' || a.status == 'PENDIENTE';
    return ManagementCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(personName(user), style: CampusTheme.cardTitle),
      Text('Boleta: ${field(user, 'boleta')}', style: CampusTheme.body),
      if (field(user, 'correoInstitucional').isNotEmpty) Text(field(user, 'correoInstitucional'), style: CampusTheme.caption),
      const SizedBox(height: 8), PostulacionStatus(application: a),
      if ((a.observation ?? '').isNotEmpty) ...[const SizedBox(height: 8), Text('Observación: ${a.observation}', style: CampusTheme.body)],
      if (open) ...[const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: [
        if (a.status == 'ENVIADA') OutlinedButton(onPressed: _busy ? null : () => _act(a, 'revision'), child: const Text('En revisión')),
        ElevatedButton(style: CampusTheme.primaryButton, onPressed: _busy ? null : () => _act(a, 'aprobar'), child: const Text('Aprobar')),
        OutlinedButton(onPressed: _busy ? null : () => _act(a, 'rechazar'), style: OutlinedButton.styleFrom(foregroundColor: CampusTheme.error), child: const Text('Rechazar')),
      ])],
    ]));
  }
  @override
  Widget build(BuildContext context) => DefaultTabController(length: 2, child: Scaffold(
    backgroundColor: CampusTheme.paper,
    appBar: AppBar(backgroundColor: CampusTheme.paper, foregroundColor: CampusTheme.ink,
      title: const Text('clubhub.', style: CampusTheme.logo),
      actions: [IconButton(onPressed: _busy ? null : _refresh, tooltip: 'Actualizar', icon: const Icon(Icons.refresh))],
      bottom: const TabBar(labelColor: CampusTheme.blue, indicatorColor: CampusTheme.blue, tabs: [Tab(text: 'Solicitudes'), Tab(text: 'Integrantes')]),
    ),
    body: FutureBuilder<_ManagerData>(future: _future, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(color: CampusTheme.blue));
      if (snapshot.hasError) return Padding(padding: const EdgeInsets.all(24), child: ManagementError(error: snapshot.error!, retry: _refresh));
      final data = snapshot.requireData;
      if (data.club == null) {
        return ListView(padding: const EdgeInsets.all(24), children: [
        const ManagementHeader(label: 'CAMPUS / RESPONSABLE', title: 'Mi gestión', subtitle: 'Todavía no tienes un club asignado. Contacta al administrador.'),
        ElevatedButton(style: CampusTheme.primaryButton, onPressed: _refresh, child: const Text('Actualizar')),
      ]);
      }
      final name = field(data.club, 'nombre');
      final pending = data.applications.where((a) => a['estado'] == 'ENVIADA' || a['estado'] == 'PENDIENTE').length;
      return TabBarView(children: [
        RefreshIndicator(onRefresh: _refresh, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(24), children: [
          ManagementHeader(label: 'CAMPUS / MI GESTIÓN', title: name, subtitle: '$pending solicitudes por resolver · ${data.members.length} integrantes'),
          ElevatedButton.icon(style: CampusTheme.primaryButton, onPressed: _busy ? null : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExtrasScreen(clubId: field(data.club,'id'), clubName: name, manage: true))), icon: const Icon(Icons.campaign_outlined), label: const Text('Gestionar anuncios y eventos')),
          const SizedBox(height: 16),
          if (_busy) const LinearProgressIndicator(color: CampusTheme.blue),
          if (data.applications.isEmpty) const Text('No hay solicitudes de ingreso.', style: CampusTheme.body),
          ...data.applications.map(_application),
        ])),
        RefreshIndicator(onRefresh: _refresh, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(24), children: [
          ManagementHeader(label: 'CAMPUS / MI GESTIÓN', title: 'Integrantes', subtitle: '${data.members.length} alumnos inscritos en $name'),
          if (data.members.isEmpty) const Text('Todavía no hay integrantes.', style: CampusTheme.body),
          for (final member in data.members) ManagementCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(personName(member), style: CampusTheme.cardTitle),
            Text('Boleta: ${field(member, 'boleta')}', style: CampusTheme.body),
            if (field(member, 'correoInstitucional').isNotEmpty) Text(field(member, 'correoInstitucional'), style: CampusTheme.caption),
          ])),
        ])),
      ]);
    }),
  ));
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog();
  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}
class _RejectDialogState extends State<_RejectDialog> {
  final _reason = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() { _reason.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rechazar solicitud'),
    content: Form(key: _form, child: TextFormField(controller: _reason, maxLength: 2000, maxLines: 4,
      decoration: managementInput('Motivo del rechazo'), validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe un motivo' : null)),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(onPressed: () { if (_form.currentState!.validate()) Navigator.pop(context, _reason.text.trim()); }, child: const Text('Rechazar'))],
  );
}
