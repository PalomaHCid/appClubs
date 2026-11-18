import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../data/models/club_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../clubs/providers/clubs_provider.dart';
import '../providers/applications_provider.dart';

class ClubDetailScreen extends StatefulWidget {
  final String clubId;

  const ClubDetailScreen({super.key, required this.clubId});

  @override
  State<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends State<ClubDetailScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _boletaController = TextEditingController();

  bool _isSubmitting = false;

  bool _canApply(ClubModel club) => club.statusConfirmed && club.isOpen;

  @override
  void dispose() {
    _boletaController.dispose();
    super.dispose();
  }

  // Mostrar mensajes al usuario.
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  // Enviar postulación sin documento adjunto.
  Future<void> _submitApplication(ClubModel club) async {
    if (!_canApply(club)) {
      _showMessage('La convocatoria de este club no está disponible.');
      return;
    }

    final profile = context.read<AuthProvider>().profile;

    if (profile == null) {
      _showMessage('No se pudo cargar tu perfil.');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final error = await context.read<ApplicationsProvider>().submitApplication(
      clubId: club.id,
      fullName: profile.fullName,
      boleta: _boletaController.text.trim(),
    );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    if (error != null) {
      _showMessage(error);
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.check_circle, color: Colors.green, size: 55),
          title: const Text('¡Postulación enviada!'),
          content: const Text(
            'Tu postulación se registró correctamente. '
            'Podrás consultar su estado posteriormente.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Aceptar'),
            ),
          ],
        );
      },
    );

    if (mounted) {
      context.pop();
    }
  }

  // Mostrar información del club.
  Widget _buildInfoRow(IconData icon, String title, String value) {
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
                  value.isEmpty ? 'Por confirmar' : value,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clubsProvider = context.watch<ClubsProvider>();
    final club = clubsProvider.clubById(widget.clubId);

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
          : _buildClubDetail(club),
    );
  }

  Widget _buildClubDetail(ClubModel club) {
    final authProvider = context.watch<AuthProvider>();
    final profile = authProvider.profile;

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
                  Chip(
                    label: Text(club.category),
                    avatar: const Icon(Icons.category, size: 18),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    club.description,
                    style: const TextStyle(fontSize: 15, height: 1.5),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Icon(
                        club.statusConfirmed
                            ? (club.isOpen ? Icons.check_circle : Icons.lock)
                            : Icons.info_outline,
                        color: club.statusConfirmed
                            ? (club.isOpen ? Colors.green : Colors.red)
                            : Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          !club.statusConfirmed
                              ? 'Estado de convocatoria por confirmar'
                              : club.isOpen
                              ? 'Convocatoria abierta'
                              : 'Convocatoria cerrada',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Datos de contacto.
          _buildSectionTitle('Información del club'),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  _buildInfoRow(Icons.person, 'Coordinador', club.coordinator),
                  _buildInfoRow(Icons.email, 'Correo electrónico', club.email),
                  _buildInfoRow(Icons.location_on, 'Ubicación', club.location),
                  _buildInfoRow(Icons.schedule, 'Horario', club.schedule),
                  _buildInfoRow(Icons.public, 'Red social', club.socialMedia),
                  _buildInfoRow(Icons.language, 'Sitio web', club.website),
                ],
              ),
            ),
          ),

          // Requisitos.
          _buildSectionTitle('Requisitos de ingreso'),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: club.requirements.isEmpty
                  ? const Text(
                      'Los requisitos de ingreso están '
                      'pendientes de confirmación.',
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: club.requirements.map((requirement) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.check_circle_outline, size: 20),
                              const SizedBox(width: 10),
                              Expanded(child: Text(requirement)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ),

          // Convocatoria.
          _buildSectionTitle('Convocatoria'),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: _buildInfoRow(
                Icons.calendar_month,
                'Fecha límite de postulación',
                club.deadline,
              ),
            ),
          ),

          // Formulario de postulación.
          _buildSectionTitle('Formulario de postulación'),

          if (!_canApply(club))
            Card(
              color: Colors.orange.shade50,
              child: const Padding(
                padding: EdgeInsets.all(15),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'La postulación todavía no está '
                        'habilitada. Consulta con el '
                        'coordinador del club para confirmar '
                        'la convocatoria.',
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (authProvider.isLoadingProfile && profile == null)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (profile == null)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No se pudo cargar tu perfil. '
                  'Vuelve a iniciar sesión para continuar.',
                ),
              ),
            )
          else
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    initialValue: profile.fullName,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Nombre completo',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _boletaController,
                    decoration: const InputDecoration(
                      labelText: 'Número de boleta',
                      prefixIcon: Icon(Icons.badge),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Ingresa tu número de boleta.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : () => _submitApplication(club),
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                      label: Text(
                        _isSubmitting
                            ? 'Enviando postulación...'
                            : 'Enviar postulación',
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
