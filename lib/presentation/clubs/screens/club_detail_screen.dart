import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/club_model.dart';
import '../../providers/clubs_provider.dart';

class ClubDetailScreen extends StatelessWidget {
  final String clubId;

  const ClubDetailScreen({super.key, required this.clubId});

  @override
  Widget build(BuildContext context) {
    final clubsProvider = context.watch<ClubsProvider>();
    final club = clubsProvider.clubById(clubId);

    return Scaffold(
      appBar: AppBar(title: const Text('Detalles del club'), centerTitle: true),
      body: clubsProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : club == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No se encontró el club solicitado.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : _ClubDetail(club: club),
    );
  }
}

class _ClubDetail extends StatelessWidget {
  const _ClubDetail({required this.club});

  final ClubModel club;

  @override
  Widget build(BuildContext context) {
    final students = club.totalStudents == 1
        ? '1 alumno'
        : '${club.totalStudents} alumnos';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Información principal.
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    club.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: Text(club.category),
                        avatar: const Icon(Icons.category, size: 18),
                      ),
                      Chip(
                        label: Text(club.code),
                        avatar: const Icon(Icons.tag, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    club.description,
                    style: const TextStyle(fontSize: 15, height: 1.5),
                  ),
                ],
              ),
            ),
          ),

          const _SectionTitle('Información del club'),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.person,
                    title: 'Responsable',
                    value: club.manager ?? 'Sin responsable asignado',
                  ),
                  _InfoRow(
                    icon: Icons.groups,
                    title: 'Alumnos inscritos',
                    value: students,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  value,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
