
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../../data/models/club_model.dart';
import '../../../data/services/firebase_service.dart';

class ClubDetailScreen extends StatefulWidget {
  final ClubModel club;

  const ClubDetailScreen({
    super.key,
    required this.club,
  });

  @override
  State<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends State<ClubDetailScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _boletaController = TextEditingController();

  PlatformFile? _selectedDocument;

  bool _isSubmitting = false;

  static const int _maxFileSize = 5 * 1024 * 1024;

  bool get _canApply =>
      widget.club.statusConfirmed && widget.club.isOpen;

  @override
  void dispose() {
    _nameController.dispose();
    _boletaController.dispose();
    super.dispose();
  }

  // Seleccionar documento desde el dispositivo.
  Future<void> _pickDocument() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (file == null) return;

      final fileSize = await file.length();

      if (fileSize == null) {
        _showMessage(
          'No se pudo determinar el tamaño del archivo.',
        );
        return;
      }

      if (fileSize == 0) {
        _showMessage('El archivo está vacío.');
        return;
      }

      if (fileSize > _maxFileSize) {
        _showMessage(
          'El archivo no debe superar los 5 MB.',
        );
        return;
      }

      if (!mounted) return;

      setState(() {
        _selectedDocument = file;
      });
    } catch (e) {
      _showMessage('Error al seleccionar el documento: $e');
    }
  }

  // Identificar el formato del documento.
  String _getContentType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();

    switch (extension) {
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      default:
        return 'application/octet-stream';
    }
  }

  // Mostrar mensajes al usuario.
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Enviar postulación a Firebase.
  Future<void> _submitApplication() async {
    if (!_canApply) {
      _showMessage(
        'La convocatoria de este club no está disponible.',
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDocument == null) {
      _showMessage(
        'Debes seleccionar un documento para continuar.',
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final fileSize = await _selectedDocument!.length();

      if (fileSize == null || fileSize == 0) {
        throw Exception('No se pudo leer el documento.');
      }

      if (fileSize > _maxFileSize) {
        throw Exception(
          'El documento supera el límite de 5 MB.',
        );
      }

      final documentBytes =
          await _selectedDocument!.readAsBytes();

      await FirebaseService().submitApplication(
        clubId: widget.club.id,
        fullName: _nameController.text.trim(),
        boleta: _boletaController.text.trim(),
        documentBytes: documentBytes,
        fileName: _selectedDocument!.name,
        contentType: _getContentType(
          _selectedDocument!.name,
        ),
      );

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            icon: const Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 55,
            ),
            title: const Text('¡Postulación enviada!'),
            content: const Text(
              'Tu postulación se registró correctamente. '
              'Podrás consultar su estado posteriormente.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Aceptar'),
              ),
            ],
          );
        },
      );

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      _showMessage(
        'No se pudo enviar la postulación. $e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // Mostrar información del club.
  Widget _buildInfoRow(
    IconData icon,
    String title,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  value.isEmpty ? 'Por confirmar' : value,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                  ),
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
      padding: const EdgeInsets.only(
        top: 18,
        bottom: 10,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final club = widget.club;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalles del club'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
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
                      avatar: const Icon(
                        Icons.category,
                        size: 18,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      club.description,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Icon(
                          club.statusConfirmed
                              ? (club.isOpen
                                  ? Icons.check_circle
                                  : Icons.lock)
                              : Icons.info_outline,
                          color: club.statusConfirmed
                              ? (club.isOpen
                                  ? Colors.green
                                  : Colors.red)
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
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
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
                    _buildInfoRow(
                      Icons.person,
                      'Coordinador',
                      club.coordinator,
                    ),
                    _buildInfoRow(
                      Icons.email,
                      'Correo electrónico',
                      club.email,
                    ),
                    _buildInfoRow(
                      Icons.location_on,
                      'Ubicación',
                      club.location,
                    ),
                    _buildInfoRow(
                      Icons.schedule,
                      'Horario',
                      club.schedule,
                    ),
                    _buildInfoRow(
                      Icons.public,
                      'Red social',
                      club.socialMedia,
                    ),
                    _buildInfoRow(
                      Icons.language,
                      'Sitio web',
                      club.website,
                    ),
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
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: club.requirements.map((requirement) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 5,
                            ),
                            child: Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle_outline,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(requirement),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ),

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

            if (!_canApply)
              Card(
                color: Colors.orange.shade50,
                child: const Padding(
                  padding: EdgeInsets.all(15),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.orange,
                      ),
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
            else
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre completo',
                        prefixIcon: Icon(Icons.person),
                        border: OutlineInputBorder(),
                      ),
                      textCapitalization:
                          TextCapitalization.words,
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty) {
                          return 'Ingresa tu nombre completo.';
                        }

                        return null;
                      },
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
                        if (value == null ||
                            value.trim().isEmpty) {
                          return 'Ingresa tu número de boleta.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 18),

                    // Selector de documento.
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed:
                            _isSubmitting ? null : _pickDocument,
                        icon: const Icon(Icons.upload_file),
                        label: Text(
                          _selectedDocument == null
                              ? 'Seleccionar documento'
                              : 'Cambiar documento',
                        ),
                      ),
                    ),

                    if (_selectedDocument != null)
                      Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.insert_drive_file,
                          ),
                          title: Text(
                            _selectedDocument!.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: const Text(
                            'Documento seleccionado',
                          ),
                          trailing: IconButton(
                            tooltip: 'Quitar documento',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: _isSubmitting
                                ? null
                                : () {
                                    setState(() {
                                      _selectedDocument = null;
                                    });
                                  },
                          ),
                        ),
                      ),

                    const SizedBox(height: 8),
                    Text(
                      'Formatos permitidos: PDF, JPG, JPEG y PNG. '
                      'Tamaño máximo: 5 MB.',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Enviar postulación.
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting
                            ? null
                            : _submitApplication,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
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
      ),
    );
  }
}
