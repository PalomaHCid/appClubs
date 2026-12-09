/// Anuncio de un club tal como lo devuelven `GET /api/clubs/:clubId/anuncios`
/// y `POST /api/clubs/:clubId/anuncios`.
class AnuncioModel {
  const AnuncioModel({
    required this.id,
    required this.title,
    required this.content,
    this.imageUrl,
    this.eventDate,
    this.place,
    this.expiresAt,
    this.isActive = true,
    this.createdAt,
    this.eventTypeId,
    this.eventType,
    this.author,
  });

  final String id;
  final String title;
  final String content;

  /// URL pública en Supabase Storage, o `null` si el anuncio no tiene imagen.
  final String? imageUrl;

  /// Fechas ya convertidas a la zona horaria local.
  final DateTime? eventDate;
  final DateTime? expiresAt;
  final DateTime? createdAt;

  final String? place;

  /// `false` si `expiraEn` ya pasó.
  final bool isActive;

  final String? eventTypeId;
  final String? eventType;

  /// Nombre y apellido paterno del autor.
  final String? author;

  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  /// `true` si el evento todavía no ocurre.
  bool get isUpcoming =>
      eventDate != null && eventDate!.isAfter(DateTime.now());

  factory AnuncioModel.fromApi(Map<String, dynamic> json) {
    final tipo = json['tipoEvento'];
    final autor = json['autor'];

    String? author;
    if (autor is Map<String, dynamic>) {
      author = [autor['nombre'], autor['apellidoPaterno']]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .join(' ');
      if (author.isEmpty) author = null;
    }

    return AnuncioModel(
      id: json['id'] as String? ?? '',
      title: json['titulo'] as String? ?? '',
      content: json['contenido'] as String? ?? '',
      imageUrl: _text(json['imagenUrl']),
      eventDate: _date(json['fechaEvento']),
      place: _text(json['lugar']),
      expiresAt: _date(json['expiraEn']),
      isActive: json['vigente'] != false,
      createdAt: _date(json['createdAt']),
      eventTypeId: tipo is Map<String, dynamic> ? tipo['id'] as String? : null,
      eventType: tipo is Map<String, dynamic> ? tipo['nombre'] as String? : null,
      author: author,
    );
  }

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.tryParse(value.toString())?.toLocal();
}
