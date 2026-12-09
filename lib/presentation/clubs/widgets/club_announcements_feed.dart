import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../data/models/anuncio_model.dart';
import '../../../data/models/club_model.dart';
import '../../../data/repositories/anuncios_repository.dart';
import '../../common/theme/campus_theme.dart';
import '../../common/widgets/api_error_view.dart';
import '../../providers/auth_provider.dart';
import '../../providers/reminders_provider.dart';

// ============================================================
// FEED DE ANUNCIOS DEL CLUB (estilo Instagram)
// Cada anuncio es una publicación: encabezado con el club, la imagen
// cuadrada si tiene una y abajo el texto. Sin imagen se muestra solo
// el texto del anuncio.
// ============================================================

class ClubAnnouncementsFeed extends StatefulWidget {
  const ClubAnnouncementsFeed({super.key, required this.club});

  final ClubModel club;

  @override
  State<ClubAnnouncementsFeed> createState() => ClubAnnouncementsFeedState();
}

class ClubAnnouncementsFeedState extends State<ClubAnnouncementsFeed> {
  late final AnunciosRepository _repository;
  late Future<List<AnuncioModel>> _future;

  @override
  void initState() {
    super.initState();
    _repository = AnunciosRepository(context.read<ApiClient>());
    _future = _fetch();
  }

  // Feed del club: solo anuncios vigentes, del más reciente al más antiguo.
  Future<List<AnuncioModel>> _fetch() =>
      _repository.fetchByClub(widget.club.id, onlyActive: true);

  /// Vuelve a pedir los anuncios (pull-to-refresh del detalle).
  Future<void> reload() async {
    if (!mounted) return;
    final next = _fetch();
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {
      // El FutureBuilder muestra el error.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('03 / LO ÚLTIMO DEL CLUB',
              style: CampusTheme.editorialLabel),
          const SizedBox(height: 12),
          const Text('Anuncios.', style: CampusTheme.sectionTitle),
          const SizedBox(height: 18),
          FutureBuilder<List<AnuncioModel>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(color: CampusTheme.blue),
                  ),
                );
              }

              if (snapshot.hasError) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ApiErrorView(error: ApiException.from(snapshot.error!)),
                    const SizedBox(height: 12),
                    Align(
                      child: TextButton.icon(
                        onPressed: reload,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Reintentar'),
                      ),
                    ),
                  ],
                );
              }

              final posts = snapshot.requireData;
              if (posts.isEmpty) return const _EmptyFeed();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final post in posts) ...[
                    _AnuncioPost(club: widget.club, anuncio: post),
                    const SizedBox(height: 20),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PUBLICACIÓN
// ============================================================

class _AnuncioPost extends StatelessWidget {
  const _AnuncioPost({required this.club, required this.anuncio});

  final ClubModel club;
  final AnuncioModel anuncio;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(CampusTheme.cardRadius),
        border: Border.all(color: CampusTheme.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PostHeader(club: club, anuncio: anuncio),
          if (anuncio.hasImage) _PostImage(url: anuncio.imageUrl!),
          _PostBody(anuncio: anuncio),
        ],
      ),
    );
  }
}

class _PostHeader extends StatelessWidget {
  const _PostHeader({required this.club, required this.anuncio});

  final ClubModel club;
  final AnuncioModel anuncio;

  String get _initials {
    final code = club.code.trim();
    if (code.isNotEmpty) {
      return code.length > 3 ? code.substring(0, 3) : code;
    }
    return club.name.trim().isEmpty ? '?' : club.name.trim()[0];
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (anuncio.author != null) anuncio.author!,
      if (anuncio.createdAt != null) _timeAgo(anuncio.createdAt!),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: CampusTheme.ink,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials.toUpperCase(),
              style: const TextStyle(
                color: CampusTheme.cream,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  club.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CampusTheme.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CampusTheme.caption,
                  ),
              ],
            ),
          ),
          if (anuncio.eventType != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFE4E9FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                anuncio.eventType!.toUpperCase(),
                style: const TextStyle(
                  color: CampusTheme.blue,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PostImage extends StatelessWidget {
  const _PostImage({required this.url});

  final String url;

  void _openViewer(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _ImageViewer(url: url),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openViewer(context),
      child: AspectRatio(
        aspectRatio: 1,
        child: ColoredBox(
          color: CampusTheme.softBackground,
          child: Image.network(
            url,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              final total = progress.expectedTotalBytes;
              return Center(
                child: CircularProgressIndicator(
                  color: CampusTheme.blue,
                  value: total == null
                      ? null
                      : progress.cumulativeBytesLoaded / total,
                ),
              );
            },
            errorBuilder: (_, _, _) => const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.broken_image_outlined,
                      color: CampusTheme.muted, size: 36),
                  SizedBox(height: 6),
                  Text('Imagen no disponible', style: CampusTheme.caption),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageViewer extends StatelessWidget {
  const _ImageViewer({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: InteractiveViewer(
          maxScale: 4,
          child: Image.network(url, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

class _PostBody extends StatefulWidget {
  const _PostBody({required this.anuncio});

  final AnuncioModel anuncio;

  @override
  State<_PostBody> createState() => _PostBodyState();
}

class _PostBodyState extends State<_PostBody> {
  static const _collapsedLines = 4;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final anuncio = widget.anuncio;
    final isStudent =
        context.watch<AuthProvider>().profile?.isStudent == true;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            anuncio.title,
            style: TextStyle(
              color: CampusTheme.ink,
              // Sin imagen el título hace de portada.
              fontSize: anuncio.hasImage ? 15 : 19,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          LayoutBuilder(builder: (context, constraints) {
            const style = TextStyle(
              color: CampusTheme.muted,
              fontSize: 14,
              height: 1.55,
            );
            final painter = TextPainter(
              text: TextSpan(text: anuncio.content, style: style),
              maxLines: _collapsedLines,
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout(maxWidth: constraints.maxWidth);
            final overflows = painter.didExceedMaxLines;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  anuncio.content,
                  style: style,
                  maxLines: _expanded ? null : _collapsedLines,
                  overflow: _expanded ? null : TextOverflow.ellipsis,
                ),
                if (overflows)
                  GestureDetector(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _expanded ? 'ver menos' : 'ver más',
                        style: const TextStyle(
                          color: CampusTheme.blue,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }),
          if (anuncio.eventDate != null || anuncio.place != null) ...[
            const SizedBox(height: 12),
            if (anuncio.eventDate != null)
              _InfoRow(
                icon: Icons.event_outlined,
                text: _formatDate(anuncio.eventDate!),
              ),
            if (anuncio.place != null)
              _InfoRow(icon: Icons.place_outlined, text: anuncio.place!),
          ],
          if (isStudent) _ReminderButton(anuncio: anuncio),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: CampusTheme.blue),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: CampusTheme.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Recordatorio local para alumnos (solo eventos futuros).
class _ReminderButton extends StatelessWidget {
  const _ReminderButton({required this.anuncio});

  final AnuncioModel anuncio;

  @override
  Widget build(BuildContext context) {
    final reminders = context.watch<RemindersProvider>();
    final active = reminders.hasReminder(anuncio.id);
    if (!active && !anuncio.isUpcoming) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TextButton.icon(
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
        ),
        onPressed: reminders.busy || (!active && !reminders.enabled)
            ? null
            : () async {
                final messenger = ScaffoldMessenger.of(context);
                final ok = active
                    ? await reminders.cancel(anuncio.id)
                    : await reminders.schedule(
                        eventId: anuncio.id,
                        title: anuncio.title,
                        eventTime: anuncio.eventDate!,
                      );
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(
                    content: Text(ok
                        ? (active
                            ? 'Recordatorio cancelado.'
                            : 'Recordatorio programado (${reminders.minutes} min antes).')
                        : (reminders.error ??
                            'No se pudo completar la operación.')),
                  ));
              },
        icon: Icon(active
            ? Icons.notifications_off_outlined
            : Icons.notifications_active_outlined),
        label: Text(active
            ? 'Cancelar recordatorio'
            : reminders.enabled
                ? 'Recordarme (${reminders.minutes} min antes)'
                : 'Activa los recordatorios en Preferencias'),
      ),
    );
  }
}

// ============================================================
// ESTADO VACÍO
// ============================================================

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: CampusTheme.softBackground,
        borderRadius: BorderRadius.circular(CampusTheme.cardRadius),
      ),
      child: const Column(
        children: [
          Icon(Icons.campaign_outlined, color: CampusTheme.blue, size: 34),
          SizedBox(height: 10),
          Text(
            'Este club todavía no tiene anuncios vigentes.',
            textAlign: TextAlign.center,
            style: CampusTheme.body,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FORMATO DE FECHAS
// ============================================================

const _months = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

String _formatDate(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${date.day} ${_months[date.month - 1]} ${date.year} · $hour:$minute';
}

String _timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'ahora';
  if (diff.inMinutes < 60) return 'hace ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'hace ${diff.inHours} h';
  if (diff.inDays < 7) return 'hace ${diff.inDays} d';
  return '${date.day} ${_months[date.month - 1]} ${date.year}';
}
