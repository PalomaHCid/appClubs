import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/application_model.dart';
import '../../clubs/providers/clubs_provider.dart';
import '../providers/applications_provider.dart';

class MyApplicationsScreen extends StatelessWidget {
  const MyApplicationsScreen({super.key});

  Color _getStatusColor(ApplicationStatus status) {
    return switch (status) {
      ApplicationStatus.pendiente => Colors.orange,
      ApplicationStatus.aceptada => Colors.green,
      ApplicationStatus.rechazada => Colors.red,
      ApplicationStatus.desconocido => Colors.grey,
    };
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Fecha pendiente';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    return '$day/$month/$year';
  }

  /// El nombre se toma de los clubes ya cargados en [ClubsProvider],
  /// sin hacer una consulta a Firestore por cada postulación.
  String _getClubName(ClubsProvider clubsProvider, String clubId) {
    if (clubsProvider.isLoading) return 'Cargando club...';

    final club = clubsProvider.clubById(clubId);

    if (club == null) return 'Club no disponible';

    return club.name.isEmpty ? 'Club sin nombre' : club.name;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FC),
      appBar: AppBar(
        title: const Text('Mis postulaciones'),
        centerTitle: true,
        backgroundColor: const Color(0xFF3949AB),
        foregroundColor: Colors.white,
      ),
      body: Consumer2<ApplicationsProvider, ClubsProvider>(
        builder: (context, applicationsProvider, clubsProvider, _) {
          if (applicationsProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (applicationsProvider.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  applicationsProvider.error!,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final applications = applicationsProvider.applications;

          if (applications.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      size: 65,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Aún no tienes postulaciones',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cuando envíes una solicitud a un club, '
                      'podrás consultar aquí su estado.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(18),
            itemCount: applications.length,
            itemBuilder: (context, index) {
              final application = applications[index];

              final status = application.status;
              final date = _formatDate(application.createdAt);

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                color: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(17),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getClubName(clubsProvider, application.clubId),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF252542),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(
                            Icons.person_outline,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(application.fullName),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text('Fecha de solicitud: $date'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Text(
                            'Estado: ',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(status)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              status.label,
                              style: TextStyle(
                                color: _getStatusColor(status),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Documento adjunto: No disponible por el momento.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
