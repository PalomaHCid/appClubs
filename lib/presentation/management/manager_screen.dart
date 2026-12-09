import '../common/widgets/campus_animations.dart';
import 'management_action_card.dart';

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
import 'requirements_screen.dart';
import 'application_review_screen.dart';

class ManagerScreen extends StatefulWidget {
  const ManagerScreen({super.key});

  @override
  State<ManagerScreen> createState() => _ManagerScreenState();
}

class _ManagerData {
  const _ManagerData(this.club, this.applications, this.members);

  final Map<String, dynamic>? club;
  final List<Map<String, dynamic>> applications;
  final List<Map<String, dynamic>> members;
}

class _ManagerScreenState extends State<ManagerScreen> {
  late final ManagementRepository _repo;
  late final String? _uid;
  late Future<_ManagerData> _future;

  String _filter = 'TODAS';
  bool _removingMember = false;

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

    for (final item in clubs) {
      if (_uid != null && field(nested(item, 'responsable'), 'id') == _uid) {
        club = item;
        break;
      }
    }

    if (club == null) {
      return const _ManagerData(null, [], []);
    }

    final id = field(club, 'id');

    final results = await Future.wait([
      _repo.applications(id),
      _repo.members(id),
    ]);

    return _ManagerData(club, results[0], results[1]);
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
      // FutureBuilder muestra el error.
    }
  }

  Future<void> _openRequirements(Map<String, dynamic> club) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RequirementsScreen(
          clubId: field(club, 'id'),
          clubName: field(club, 'nombre'),
        ),
      ),
    );

    if (!mounted) return;

    await _refresh();
  }

  Future<void> _openApplication(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ApplicationReviewScreen(applicationId: id),
      ),
    );

    if (!mounted) return;

    if (context.read<AuthProvider>().uid != _uid) {
      return;
    }

    await _refresh();

    if (!mounted) return;

    try {
      await context.read<ClubsProvider>().refresh();
    } catch (_) {
      // La actualización del catálogo es independiente.
    }
  }

  List<Map<String, dynamic>> _filteredApplications(
    List<Map<String, dynamic>> applications,
  ) {
    if (_filter == 'TODAS') {
      return applications;
    }

    return applications
        .where((item) {
          final status = field(item, 'estado');

          if (_filter == 'PENDIENTE') {
            return status == 'PENDIENTE' || status == 'ENVIADA';
          }

          return status == _filter;
        })
        .toList(growable: false);
  }

  Widget _filterBar() {
    const filters = <String, String>{
      'TODAS': 'Todas',
      'BORRADOR': 'Borradores',
      'PENDIENTE': 'En revisión',
      'CORRECCION': 'Correcciones',
      'APROBADA': 'Aprobadas',
      'RECHAZADA': 'Rechazadas',
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final entry in filters.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(entry.value),
                selected: _filter == entry.key,
                onSelected: (_) {
                  setState(() {
                    _filter = entry.key;
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _application(Map<String, dynamic> row) {
    final application = PostulacionModel.fromApi(row);
    final user = nested(row, 'usuario');

    final documents = application.latestDocuments;

    final approved = documents
        .where((item) => item['estado'] == 'APROBADO')
        .length;

    final rejected = documents
        .where((item) => item['estado'] == 'RECHAZADO')
        .length;

    final pending = documents
        .where((item) => item['estado'] == 'PENDIENTE')
        .length;

    return ManagementCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(personName(user), style: CampusTheme.cardTitle),
          const SizedBox(height: 4),
          Text('Boleta: ${field(user, 'boleta')}', style: CampusTheme.body),
          if (field(user, 'correoInstitucional').isNotEmpty)
            Text(
              field(user, 'correoInstitucional'),
              style: CampusTheme.caption,
            ),
          const SizedBox(height: 12),
          CampusAnimatedStatus(
            status: field(row, 'estado'),
            child: PostulacionStatus(application: application),
          ),
          const SizedBox(height: 12),
          Text(
            '${documents.length} documentos adjuntos',
            style: CampusTheme.cardTitle.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _documentCount(
                Icons.check_circle_outline,
                '$approved aprobados',
                CampusTheme.success,
              ),
              _documentCount(
                Icons.schedule_outlined,
                '$pending pendientes',
                CampusTheme.blue,
              ),
              _documentCount(
                Icons.cancel_outlined,
                '$rejected rechazados',
                CampusTheme.error,
              ),
            ],
          ),
          if (application.observation?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 12),
            Text(
              'Observación: ${application.observation}',
              style: CampusTheme.body,
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: CampusTheme.primaryButton,
            onPressed: () => _openApplication(application.id),
            icon: const Icon(Icons.folder_open_outlined),
            label: Text(
              application.isUnderReview
                  ? 'Revisar documentación'
                  : 'Ver solicitud',
            ),
          ),
        ],
      ),
    );
  }

  Widget _documentCount(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: color, fontSize: 12)),
      ],
    );
  }

  Widget _applicationsTab(_ManagerData data) {
    final club = data.club!;
    final name = field(club, 'nombre');

    final pending = data.applications
        .where(
          (item) =>
              item['estado'] == 'ENVIADA' || item['estado'] == 'PENDIENTE',
        )
        .length;

    final applications = _filteredApplications(data.applications);

    return RefreshIndicator(
      color: CampusTheme.blue,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          ManagementHeader(
            label: 'CAMPUS / MI GESTIÓN',
            title: name,
            subtitle:
                '$pending solicitudes por resolver · '
                '${data.members.length} integrantes',
          ),
          ManagementActionCard(
            icon: Icons.assignment_outlined,
            title: 'Documentos requeridos',
            subtitle: 'Configura los documentos de ingreso.',
            primary: true,
            onTap: () => _openRequirements(club),
          ),
          const SizedBox(height: 10),
          ManagementActionCard(
            icon: Icons.campaign_outlined,
            title: 'Anuncios y eventos',
            subtitle: 'Publica y administra actividades.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ExtrasScreen(
                  clubId: field(club, 'id'),
                  clubName: name,
                  manage: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Builder(
            builder: (tabContext) => ManagementActionCard(
              icon: Icons.groups_outlined,
              title: 'Integrantes',
              subtitle: '${data.members.length} estudiantes inscritos',
              onTap: () => DefaultTabController.of(tabContext).animateTo(1),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Solicitudes de ingreso', style: CampusTheme.sectionTitle),
          const SizedBox(height: 12),
          _filterBar(),
          const SizedBox(height: 16),
          if (applications.isEmpty)
            const ManagementCard(
              child: Text(
                'No hay solicitudes para este estado.',
                style: CampusTheme.body,
              ),
            ),
          for (final application in applications) _application(application),
        ],
      ),
    );
  }

  Future<void> _removeMember(
    _ManagerData data,
    Map<String, dynamic> member,
  ) async {
    if (_removingMember ||
        !mounted ||
        _uid == null ||
        context.read<AuthProvider>().uid != _uid) {
      return;
    }
    final clubId = field(data.club, 'id');
    final memberId = field(member, 'id');
    if (clubId.isEmpty || memberId.isEmpty) return;
    setState(() => _removingMember = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Dar de baja al integrante'),
          content: Text(
            '¿Dar de baja a ${personName(member)}? Su cuenta y sus postulaciones se conservarán.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmar baja'),
            ),
          ],
        ),
      );
      if (!mounted ||
          context.read<AuthProvider>().uid != _uid ||
          confirmed != true) {
        return;
      }
      await _repo.removeMember(clubId, memberId);
      if (!mounted || context.read<AuthProvider>().uid != _uid) return;
      managementMessage(context, 'Integrante dado de baja.');
      await _refresh();
      if (mounted && context.read<AuthProvider>().uid == _uid) {
        try {
          await context.read<ClubsProvider>().refresh();
        } catch (_) {
          // La baja ya se registró; el catálogo puede actualizarse después.
        }
      }
    } catch (error) {
      if (mounted && context.read<AuthProvider>().uid == _uid) {
        managementMessage(context, ApiException.from(error).fullMessage);
        await _refresh();
      }
    } finally {
      if (mounted) setState(() => _removingMember = false);
    }
  }

  Widget _membersTab(_ManagerData data) {
    final name = field(data.club, 'nombre');

    return RefreshIndicator(
      color: CampusTheme.blue,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          ManagementHeader(
            label: 'CAMPUS / MI GESTIÓN',
            title: 'Integrantes',
            subtitle:
                '${data.members.length} alumnos '
                'inscritos en $name',
          ),
          if (data.members.isEmpty)
            const Text('Todavía no hay integrantes.', style: CampusTheme.body),
          for (final member in data.members)
            ManagementCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(personName(member), style: CampusTheme.cardTitle),
                  Text(
                    'Boleta: ${field(member, 'boleta')}',
                    style: CampusTheme.body,
                  ),
                  if (field(member, 'correoInstitucional').isNotEmpty)
                    Text(
                      field(member, 'correoInstitucional'),
                      style: CampusTheme.caption,
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _removingMember
                        ? null
                        : () => _removeMember(data, member),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CampusTheme.error,
                    ),
                    icon: const Icon(Icons.person_remove_outlined),
                    label: const Text('Dar de baja'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: CampusTheme.paper,
        appBar: AppBar(
          backgroundColor: CampusTheme.paper,
          foregroundColor: CampusTheme.ink,
          title: const Text('clubhub.', style: CampusTheme.logo),
          actions: [
            IconButton(
              onPressed: _refresh,
              tooltip: 'Actualizar',
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            labelColor: CampusTheme.blue,
            indicatorColor: CampusTheme.blue,
            tabs: [
              Tab(text: 'Solicitudes'),
              Tab(text: 'Integrantes'),
            ],
          ),
        ),
        body: FutureBuilder<_ManagerData>(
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

            final data = snapshot.requireData;

            if (data.club == null) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const ManagementHeader(
                    label: 'CAMPUS / RESPONSABLE',
                    title: 'Mi gestión',
                    subtitle:
                        'Todavía no tienes un club '
                        'asignado. Contacta al administrador.',
                  ),
                  ElevatedButton(
                    style: CampusTheme.primaryButton,
                    onPressed: _refresh,
                    child: const Text('Actualizar'),
                  ),
                ],
              );
            }

            return TabBarView(
              children: [_applicationsTab(data), _membersTab(data)],
            );
          },
        ),
      ),
    );
  }
}
