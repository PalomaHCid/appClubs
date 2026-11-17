
class ClubModel {
  final String id;
  final String name;
  final String category;
  final String description;
  final List<String> requirements;

  // Estado de convocatoria.
  final bool isOpen;
  final bool statusConfirmed;
  final String deadline;

  // Información del club.
  final String coordinator;
  final String email;
  final String location;
  final String schedule;
  final String socialMedia;
  final String website;

  ClubModel({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    this.requirements = const [],
    this.isOpen = false,
    this.statusConfirmed = false,
    this.deadline = 'Por confirmar',
    this.coordinator = 'Por confirmar',
    this.email = 'Por confirmar',
    this.location = 'Por confirmar',
    this.schedule = 'Por confirmar',
    this.socialMedia = 'Por confirmar',
    this.website = 'Por confirmar',
  });

  factory ClubModel.fromMap(String id, Map<String, dynamic> map) {
    return ClubModel(
      id: id,
      name: map['name'] ?? '',
      category: map['category'] ?? '',
      description: map['description'] ?? '',
      requirements: List<String>.from(map['requirements'] ?? []),
      isOpen: map['isOpen'] ?? false,
      statusConfirmed: map['statusConfirmed'] ?? false,
      deadline: map['deadline'] ?? 'Por confirmar',
      coordinator: map['coordinator'] ?? 'Por confirmar',
      email: map['email'] ?? 'Por confirmar',
      location: map['location'] ?? 'Por confirmar',
      schedule: map['schedule'] ?? 'Por confirmar',
      socialMedia: map['socialMedia'] ?? 'Por confirmar',
      website: map['website'] ?? 'Por confirmar',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'description': description,
      'requirements': requirements,
      'isOpen': isOpen,
      'statusConfirmed': statusConfirmed,
      'deadline': deadline,
      'coordinator': coordinator,
      'email': email,
      'location': location,
      'schedule': schedule,
      'socialMedia': socialMedia,
      'website': website,
    };
  }
}
