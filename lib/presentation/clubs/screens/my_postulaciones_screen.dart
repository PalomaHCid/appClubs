import '../../common/widgets/campus_animations.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../data/models/postulacion_model.dart';
import '../../../data/repositories/postulaciones_repository.dart';

import '../../common/theme/campus_theme.dart';
import '../widgets/postulacion_status.dart';
import 'application_detail_screen.dart';

class MyPostulacionesScreen extends StatefulWidget {
  const MyPostulacionesScreen({super.key});

  @override
  State<MyPostulacionesScreen> createState() => _MyPostulacionesScreenState();
}

class _MyPostulacionesScreenState extends State<MyPostulacionesScreen> {
  late Future<List<PostulacionModel>> _future;

  @override
  void initState() {
    super.initState();

    _future = context.read<PostulacionesRepository>().fetchMine();
  }

  Future<void> _refresh() async {
    if (!mounted) return;

    final next = context.read<PostulacionesRepository>().fetchMine();

    setState(() {
      _future = next;
    });

    try {
      await next;
    } catch (_) {
      // FutureBuilder muestra el error.
    }
  }

  Future<void> _openApplication(PostulacionModel application) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ApplicationDetailScreen(applicationId: application.id),
      ),
    );

    if (!mounted) return;

    await _refresh();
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
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: CampusTheme.blue,
          onRefresh: _refresh,
          child: FutureBuilder<List<PostulacionModel>>(
            future: _future,
            builder: (context, snapshot) {
              final items = snapshot.data ?? const <PostulacionModel>[];

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  const Text(
                    'COMUNIDAD / SOLICITUDES',
                    style: CampusTheme.editorialLabel,
                  ),
                  const SizedBox(height: 12),
                  const Text('Mis postulaciones', style: CampusTheme.headline),
                  const SizedBox(height: 8),
                  const Text(
                    'Consulta el estado de tus '
                    'solicitudes de ingreso.',
                    style: CampusTheme.body,
                  ),
                  const SizedBox(height: 24),
                  if (snapshot.connectionState != ConnectionState.done)
                    const Center(
                      child: CircularProgressIndicator(color: CampusTheme.blue),
                    )
                  else if (snapshot.hasError) ...[
                    Text(
                      ApiException.from(snapshot.error!).fullMessage,
                      style: CampusTheme.body,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _refresh,
                      style: CampusTheme.primaryButton,
                      child: const Text('Reintentar'),
                    ),
                  ] else if (items.isEmpty) ...[
                    const Icon(
                      Icons.assignment_outlined,
                      size: 52,
                      color: CampusTheme.blue,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Todavía no tienes postulaciones.',
                      textAlign: TextAlign.center,
                      style: CampusTheme.cardTitle,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.go(AppRoutes.catalog),
                      style: CampusTheme.primaryButton,
                      child: const Text('Explorar clubes'),
                    ),
                  ] else
                    ...items.map(
                      (item) => CampusEntrance(
                        key: ValueKey(item.id),
                        child: _ApplicationCard(
                          application: item,
                          onOpen: () => _openApplication(item),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.application, required this.onOpen});

  final PostulacionModel application;
  final VoidCallback onOpen;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final date = (application.submittedAt ?? application.createdAt)?.toLocal();

    final dateLabel = application.submittedAt == null ? 'Creada' : 'Enviada';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CampusTheme.cream,
        borderRadius: BorderRadius.circular(CampusTheme.cardRadius),
        border: Border.all(color: CampusTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(application.clubName, style: CampusTheme.cardTitle),
          const SizedBox(height: 10),
          PostulacionStatus(application: application),
          const SizedBox(height: 10),
          Text(application.description, style: CampusTheme.body),
          if (date != null) ...[
            const SizedBox(height: 8),
            Text(
              '$dateLabel: ${_formatDate(date)}',
              style: CampusTheme.caption,
            ),
          ],
          if (application.observation?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              application.isRejected ? 'Motivo del rechazo' : 'Observación',
              style: CampusTheme.cardTitle.copyWith(fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(application.observation!, style: CampusTheme.body),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onOpen,
            icon: const Icon(Icons.description_outlined),
            label: Text(
              application.canEditDocuments
                  ? 'Adjuntar documentos'
                  : 'Ver solicitud',
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () =>
                context.push(AppRoutes.clubDetail(application.clubId)),
            icon: const Icon(
              Icons.arrow_forward_rounded,
              color: CampusTheme.blue,
            ),
            label: const Text(
              'Ver club',
              style: TextStyle(color: CampusTheme.blue),
            ),
          ),
        ],
      ),
    );
  }
}
