import '../../management/management_action_card.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../data/models/club_model.dart';
import '../../../data/models/postulacion_model.dart';
import '../../../data/repositories/club_repository.dart';
import '../../../data/repositories/postulaciones_repository.dart';
import '../../common/theme/campus_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/my_clubs_provider.dart';
import '../../providers/clubs_provider.dart';
import 'postulacion_status.dart';
import '../screens/application_detail_screen.dart';

// Mantiene el estado de esta consulta dentro de la pantalla del estudiante.
class ClubApplicationPanel extends StatefulWidget {
  const ClubApplicationPanel({super.key, required this.club});
  final ClubModel club;

  @override
  State<ClubApplicationPanel> createState() => _ClubApplicationPanelState();
}

class _ClubApplicationPanelState extends State<ClubApplicationPanel> {
  late Future<({bool enrolled, PostulacionModel? application})> _future;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<({bool enrolled, PostulacionModel? application})> _load() async {
    final applications = context.read<PostulacionesRepository>();

    final clubs = context.read<ClubRepository>();

    final id = widget.club.id;

    final list = await applications.fetchMine();
    final memberships = await clubs.fetchMyClubs();

    final clubApplications = list.where((item) => item.clubId == id).toList();

    clubApplications.sort(
      (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
    );

    PostulacionModel? application;

    // Priorizar cualquier solicitud activa.
    for (final item in clubApplications) {
      if (item.isActive) {
        application = item;
        break;
      }
    }

    // Si no existe una solicitud activa,
    // mostrar la más reciente del historial.
    application ??= clubApplications.isNotEmpty ? clubApplications.first : null;

    return (
      enrolled: memberships.any((item) => item.id == id),
      application: application,
    );
  }

  void _reload() {
    if (!mounted) return;

    final next = _load();

    setState(() {
      _future = next;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;

    final uid = context.read<AuthProvider>().uid;
    final repository = context.read<PostulacionesRepository>();

    setState(() => _busy = true);

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: CampusTheme.paper,
          title: const Text('Crear postulación'),
          content: Text(
            'Crearás una solicitud de ingreso a '
            '${widget.club.name}. Deberás completar '
            'los requisitos documentales antes de '
            'enviarla al responsable.',
            style: CampusTheme.body,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: CampusTheme.primaryButton,
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Continuar'),
            ),
          ],
        ),
      );

      if (!mounted ||
          confirmed != true ||
          context.read<AuthProvider>().uid != uid) {
        return;
      }

      final application = await repository.createDraft(widget.club.id);

      if (!mounted || context.read<AuthProvider>().uid != uid) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Borrador creado correctamente.')),
      );

      await _openApplication(application.id);
    } catch (error) {
      if (!mounted || context.read<AuthProvider>().uid != uid) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.from(error).fullMessage)),
      );

      _reload();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openApplication(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ApplicationDetailScreen(applicationId: id),
      ),
    );

    if (!mounted) return;

    _reload();
  }

  Future<void> _leave() async {
    if (_busy) return;
    final uid = context.read<AuthProvider>().uid;
    final memberships = context.read<MyClubsProvider>();
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Darse de baja'),
          content: const Text(
            'Dejarás de pertenecer al club. En esta versión todavía no se permite volver a postularse tras la baja. ¿Deseas continuar?',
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
          confirmed != true ||
          context.read<AuthProvider>().uid != uid) {
        return;
      }
      final error = await memberships.leave(widget.club.id);
      if (!mounted || context.read<AuthProvider>().uid != uid) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error?.fullMessage ?? 'Baja registrada correctamente.'),
        ),
      );
      _reload();
      await context.read<ClubsProvider>().refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.from(e).fullMessage)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final memberships = context.watch<MyClubsProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: CampusTheme.cream,
          borderRadius: BorderRadius.circular(CampusTheme.cardRadius),
          border: Border.all(color: CampusTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ingreso al club',
                    style: CampusTheme.sectionTitle,
                  ),
                ),
                IconButton(
                  tooltip: 'Actualizar estado',
                  onPressed: _busy ? null : _reload,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: CampusTheme.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FutureBuilder<({bool enrolled, PostulacionModel? application})>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(color: CampusTheme.blue),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ApiException.from(snapshot.error!).message,
                        style: CampusTheme.body,
                      ),
                      TextButton(
                        onPressed: _reload,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  );
                }
                final data = snapshot.data!;
                final application = data.application;
                if (data.enrolled) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ya perteneces a este club. Puedes consultarlo en Mis clubes.',
                        style: CampusTheme.body,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _busy || memberships.isProcessing
                            ? null
                            : _leave,
                        child: const Text(
                          'Darme de baja',
                          style: TextStyle(color: CampusTheme.error),
                        ),
                      ),
                    ],
                  );
                }

                if (application != null) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PostulacionStatus(application: application),
                      const SizedBox(height: 10),
                      Text(
                        application.isApproved
                            ? 'Tu solicitud fue aprobada '
                                  'anteriormente, pero ya no '
                                  'tienes una inscripción activa.'
                            : application.description,
                        style: CampusTheme.body,
                      ),
                      if (application.observation?.trim().isNotEmpty ==
                          true) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Observación: '
                          '${application.observation}',
                          style: CampusTheme.body,
                        ),
                      ],
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _openApplication(application.id),
                        icon: const Icon(Icons.description_outlined),
                        label: Text(
                          application.canEditDocuments
                              ? 'Adjuntar documentos'
                              : 'Ver solicitud',
                        ),
                      ),
                      if (application.isRejected) ...[
                        const SizedBox(height: 16),
                        ManagementActionCard(
                          icon: Icons.assignment_add,
                          title: 'Volver a solicitar ingreso',
                          subtitle: 'Crea una nueva solicitud.',
                          primary: true,
                          onTap: _busy ? null : _submit,
                        ),
                      ],
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Completa los requisitos documentales y envía '
                      'tu solicitud para formar parte de esta comunidad.',
                      style: CampusTheme.body,
                    ),
                    const SizedBox(height: 16),
                    ManagementActionCard(
                      icon: Icons.send_rounded,
                      title: 'Solicitar ingreso',
                      subtitle: 'Inicia tu solicitud y adjunta los documentos.',
                      primary: true,
                      onTap: _busy ? null : _submit,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
