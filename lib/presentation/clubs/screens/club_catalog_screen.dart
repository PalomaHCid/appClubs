
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../data/models/club_model.dart';
import '../../../data/services/firebase_service.dart';
import '../../applications/screens/club_detail_screen.dart';
import '../../../data/services/auth_service.dart';
import '../../profile/screens/profile_screen.dart';
import '../../applications/screens/my_applications_screen.dart';

class ClubCatalogScreen extends StatefulWidget {
  const ClubCatalogScreen({super.key});

  @override
  State<ClubCatalogScreen> createState() =>
      _ClubCatalogScreenState();
}

class _ClubCatalogScreenState extends State<ClubCatalogScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  final FirebaseService _firebaseService = FirebaseService();

  String selectedCategory = 'Todos';

  final List<String> categories = [
    'Todos',
    'Académico',
    'Tecnológico',
  ];

  List<ClubModel> _filterClubs(List<ClubModel> clubs) {
    final query = _searchController.text.toLowerCase().trim();

    return clubs.where((club) {
      final matchesCategory =
          selectedCategory == 'Todos' ||
          club.category == selectedCategory;

      final matchesSearch =
          club.name.toLowerCase().contains(query) ||
          club.description.toLowerCase().contains(query) ||
          club.coordinator.toLowerCase().contains(query);

      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FC),
      appBar: AppBar(
        title: const Text(
          'Hub de Clubes ESCOM-IPN',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF3949AB),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Mi cuenta',
            onSelected: (value) async {
            if (value == 'profile') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            } else if (value == 'applications') {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const MyApplicationsScreen(),
                ),
              );
            } else if (value == 'logout') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) {
                    return AlertDialog(
                      title: const Text('Cerrar sesión'),
                      content: const Text(
                        '¿Estás seguro de que deseas cerrar sesión?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(dialogContext, false);
                          },
                          child: const Text('Cancelar'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(dialogContext, true);
                          },
                          child: const Text('Cerrar sesión'),
                        ),
                      ],
                    );
                  },
                );

                if (confirm == true) {
                  try {
                    await AuthService().logout();
                  } catch (e) {
                   if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No se pudo cerrar la sesión.'),
                      ),
                    );
                  }
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem<String>(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      color: Color(0xFF3949AB),
                    ),
                    SizedBox(width: 10),
                    Text('Mi perfil'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'applications',
                child: Row(
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      color: Color(0xFF3949AB),
                    ),
                    SizedBox(width: 10),
                    Text('Mis postulaciones'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 10),
                    Text('Cerrar sesión'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 950),
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _firebaseService.getClubsStream(),
              builder: (context, snapshot) {
                // Cargando datos.
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                // Error de conexión.
                if (snapshot.hasError) {
                  return _buildErrorState(
                    'No se pudieron cargar los clubes.',
                  );
                }

                // Colección vacía.
                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return _buildEmptyDatabase();
                }

                // Convertir documentos de Firestore a ClubModel.
                final clubs = snapshot.data!.docs.map((doc) {
                  return ClubModel.fromMap(
                    doc.id,
                    doc.data(),
                  );
                }).toList();

                final visibleClubs = _filterClubs(clubs);

                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text(
                      'Explora los clubes',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF252542),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Encuentra actividades y comunidades en ESCOM.',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey.shade700,
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Aviso informativo.
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.amber.shade200,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.amber.shade900,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Los requisitos, horarios y convocatorias '
                              'están sujetos a confirmación.',
                              style: TextStyle(
                                color: Colors.brown.shade800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Buscador.
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText:
                            'Buscar clubes o coordinadores...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon:
                            _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.grey.shade300,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFF3949AB),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Categorías',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Filtros.
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: categories.map((category) {
                          final isSelected =
                              selectedCategory == category;

                          return Padding(
                            padding:
                                const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(category),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  selectedCategory = category;
                                });
                              },
                              selectedColor:
                                  const Color(0xFFDDE2FF),
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? const Color(0xFF3949AB)
                                    : Colors.grey.shade800,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              side: BorderSide(
                                color: isSelected
                                    ? const Color(0xFF3949AB)
                                    : Colors.grey.shade300,
                              ),
                              showCheckmark: false,
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    const SizedBox(height: 22),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Clubes registrados',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${visibleClubs.length} clubes',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    if (visibleClubs.isEmpty)
                      _buildEmptyState()
                    else
                      ...visibleClubs.map(_buildClubCard),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // Tarjeta de cada club.
  Widget _buildClubCard(ClubModel club) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  label: Text(club.category),
                  backgroundColor: const Color(0xFFE8EAF6),
                  labelStyle: const TextStyle(
                    color: Color(0xFF3949AB),
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide.none,
                  visualDensity: VisualDensity.compact,
                ),
                _buildStatusLabel(club),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              club.name,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF252542),
              ),
            ),

            const SizedBox(height: 8),

            Text(
              club.description,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: Colors.grey.shade700,
              ),
            ),

            const SizedBox(height: 14),

            _buildInfoRow(
              Icons.person_outline,
              club.coordinator,
            ),

            const SizedBox(height: 8),

            _buildInfoRow(
              Icons.email_outlined,
              club.email,
            ),

            if (club.location != 'Por confirmar') ...[
              const SizedBox(height: 8),
              _buildInfoRow(
                Icons.location_on_outlined,
                club.location,
              ),
            ],

            if (club.schedule != 'Por confirmar') ...[
              const SizedBox(height: 8),
              _buildInfoRow(
                Icons.schedule,
                club.schedule,
              ),
            ],

            const SizedBox(height: 12),
            const Divider(),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ClubDetailScreen(club: club),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.arrow_forward,
                  size: 18,
                ),
                label: const Text('Ver detalles'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF3949AB),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Estado de convocatoria.
  Widget _buildStatusLabel(ClubModel club) {
    if (!club.statusConfirmed) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 11,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          'Estado por confirmar',
          style: TextStyle(
            color: Colors.grey.shade800,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    final color = club.isOpen
        ? const Color(0xFF218838)
        : const Color(0xFFC62828);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: club.isOpen
            ? const Color(0xFFE1F3E5)
            : const Color(0xFFFFE5E5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        club.isOpen
            ? 'Convocatoria abierta'
            : 'Convocatoria cerrada',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Información complementaria.
  Widget _buildInfoRow(IconData icon, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 17,
          color: const Color(0xFF626B9A),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade700,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  // Base de datos vacía.
  Widget _buildEmptyDatabase() {
    return _buildMessageState(
      Icons.storage_outlined,
      'Todavía no hay clubes registrados',
      'Agrega documentos a la colección clubs de Firestore.',
    );
  }

  // Sin coincidencias.
  Widget _buildEmptyState() {
    return _buildMessageState(
      Icons.search_off,
      'No se encontraron clubes',
      'Prueba con otro nombre o categoría.',
    );
  }

  // Error de conexión.
  Widget _buildErrorState(String message) {
    return _buildMessageState(
      Icons.cloud_off,
      'Error de conexión',
      message,
    );
  }

  Widget _buildMessageState(
    IconData icon,
    String title,
    String description,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 45),
      child: Column(
        children: [
          Icon(
            icon,
            size: 55,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 5),
          Text(
            description,
            style: TextStyle(
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
