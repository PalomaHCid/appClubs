import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../common/theme/campus_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/clubs_provider.dart';
import '../providers/reminders_provider.dart';
import '../providers/my_clubs_provider.dart';
import 'management_widgets.dart';

// Consultas y formularios de los catálogos ya disponibles en la API.
class ExtrasScreen extends StatefulWidget {
  const ExtrasScreen({
    super.key,
    this.clubId,
    this.clubName,
    this.manage = false,
  });
  final String? clubId, clubName;
  final bool manage;
  @override
  State<ExtrasScreen> createState() => _ExtrasScreenState();
}

class _ExtrasScreenState extends State<ExtrasScreen> {
  late final ApiClient _api;
  late Future<List<Map<String, dynamic>>> _future;
  bool _busy = false;
  bool get categories => widget.clubId == null;
  String get path =>
      categories ? '/categorias' : '/clubs/${widget.clubId}/anuncios';
  bool get canEdit => categories
      ? context.read<AuthProvider>().profile?.isAdmin == true
      : widget.manage &&
            (context.read<AuthProvider>().profile?.isClubManager == true ||
                context.read<AuthProvider>().profile?.isAdmin == true);
  bool get canCreate =>
      canEdit &&
      (categories ||
          context.read<AuthProvider>().profile?.isClubManager == true);
  @override
  void initState() {
    super.initState();
    _api = context.read<ApiClient>();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final data = await _api.get<List<dynamic>>(
      path,
      query: !categories && !widget.manage ? {'vigentes': true} : null,
    );
    if (mounted && !categories && !widget.manage) {
      context.read<RemindersProvider>().synchronize();
    }
    return data.cast<Map<String, dynamic>>();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final f = _load();
    setState(() {
      _future = f;
    });
    try {
      await f;
    } catch (_) {
      /* FutureBuilder muestra el error. */
    }
  }

  Future<void> _edit([Map<String, dynamic>? row]) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final types = categories
          ? <Map<String, dynamic>>[]
          : (await _api.get<List<dynamic>>('/tipos-evento'))
                .cast<Map<String, dynamic>>();
      if (!mounted) return;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => _ExtraForm(
            api: _api,
            path: path,
            categories: categories,
            types: types,
            row: row,
          ),
        ),
      );
      if (!mounted || saved != true) return;
      await _refresh();
      if (mounted) {
        managementMessage(context, 'Cambios guardados.');
        await context.read<ClubsProvider>().refresh();
      }
    } catch (e) {
      if (mounted) managementMessage(context, ApiException.from(e).fullMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirmar eliminación'),
          content: Text(
            '¿Eliminar ${field(row, categories ? 'nombre' : 'titulo')}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Eliminar'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      await _api.delete<Object?>(
        '${categories ? '/categorias' : '/anuncios'}/${field(row, 'id')}',
      );
      if (!mounted) return;
      await _refresh();
      if (mounted) {
        managementMessage(context, 'Registro eliminado.');
        await context.read<ClubsProvider>().refresh();
      }
    } catch (e) {
      if (mounted) managementMessage(context, ApiException.from(e).fullMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _reminder(Map<String, dynamic> row) {
    if (!context.watch<MyClubsProvider>().isEnrolled(widget.clubId ?? '')) {
      return const SizedBox.shrink();
    }
    return Consumer<RemindersProvider>(
      builder: (context, reminders, _) {
        final id = field(row, 'id');
        final date = DateTime.tryParse(field(row, 'fechaEvento'));
        if (id.isEmpty) return const SizedBox.shrink();
        final active = reminders.hasReminder(id);
        if (!active && (date == null || !date.isAfter(DateTime.now()))) {
          return const SizedBox.shrink();
        }
        return TextButton.icon(
          onPressed: reminders.busy || (!active && !reminders.enabled)
              ? null
              : () async {
                  final ok = active
                      ? await reminders.cancel(id)
                      : await reminders.schedule(
                          eventId: id,
                          title: field(row, 'titulo'),
                          eventTime: date!,
                        );
                  if (!mounted || !context.mounted) return;
                  managementMessage(
                    context,
                    ok
                        ? (active
                              ? 'Recordatorio cancelado.'
                              : 'Recordatorio programado (${reminders.minutes} min antes).')
                        : (reminders.error ??
                              'No se pudo completar la operación.'),
                  );
                },
          icon: Icon(
            active
                ? Icons.notifications_off_outlined
                : Icons.notifications_active_outlined,
          ),
          label: Text(
            active
                ? 'Cancelar recordatorio'
                : 'Recordarme (${reminders.minutes} min antes)',
          ),
        );
      },
    );
  }

  String _date(Object? value) {
    final d = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (d == null) return '';
    return '${d.day}/${d.month}/${d.year} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CampusTheme.paper,
    appBar: AppBar(
      backgroundColor: CampusTheme.paper,
      title: const Text('clubhub.', style: CampusTheme.logo),
      actions: [
        IconButton(
          onPressed: _busy ? null : _refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: ManagementError(error: snapshot.error!, retry: _refresh),
          );
        }
        final rows = snapshot.requireData;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            children: [
              ManagementHeader(
                label: categories
                    ? 'CAMPUS / ADMINISTRACIÓN'
                    : 'CAMPUS / COMUNIDAD',
                title: categories ? 'Categorías' : 'Anuncios y eventos',
                subtitle: categories
                    ? '${rows.length} categorías registradas'
                    : widget.clubName ?? 'Comunidad del club',
              ),
              if (canCreate) ...[
                ElevatedButton.icon(
                  style: CampusTheme.primaryButton,
                  onPressed: _busy ? null : () => _edit(),
                  icon: const Icon(Icons.add),
                  label: Text(
                    categories ? 'Crear categoría' : 'Publicar anuncio',
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (rows.isEmpty)
                Text(
                  categories
                      ? 'No hay categorías.'
                      : 'No hay anuncios disponibles.',
                  style: CampusTheme.body,
                ),
              for (final row in rows)
                ManagementCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!categories)
                        Text(
                          field(
                            nested(row, 'tipoEvento'),
                            'nombre',
                          ).toUpperCase(),
                          style: CampusTheme.editorialLabel,
                        ),
                      Text(
                        field(row, categories ? 'nombre' : 'titulo'),
                        style: CampusTheme.cardTitle,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        field(row, categories ? 'descripcion' : 'contenido'),
                        style: CampusTheme.body,
                      ),
                      if (categories)
                        Text(
                          '${field(row, 'totalClubs')} clubes',
                          style: CampusTheme.caption,
                        ),
                      if (!categories) ...[
                        if (field(row, 'imagenUrl').isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Image.network(
                              field(row, 'imagenUrl'),
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Text('Imagen no disponible'),
                            ),
                          ),
                        if (row['fechaEvento'] != null)
                          Text(
                            'Evento: ${_date(row['fechaEvento'])}',
                            style: CampusTheme.caption,
                          ),
                        if (field(row, 'lugar').isNotEmpty)
                          Text(
                            'Lugar: ${field(row, 'lugar')}',
                            style: CampusTheme.caption,
                          ),
                        if (row['expiraEn'] != null)
                          Text(
                            'Vence: ${_date(row['expiraEn'])}',
                            style: CampusTheme.caption,
                          ),
                        if (widget.manage)
                          Text(
                            row['vigente'] == true ? 'Vigente' : 'Expirado',
                            style: CampusTheme.caption,
                          ),
                        if (!widget.manage &&
                            context.read<AuthProvider>().profile?.isStudent ==
                                true)
                          _reminder(row),
                      ],
                      if (canEdit)
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton.icon(
                              onPressed: _busy ? null : () => _edit(row),
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Editar'),
                            ),
                            TextButton.icon(
                              onPressed: _busy ? null : () => _delete(row),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: CampusTheme.error,
                              ),
                              label: const Text(
                                'Eliminar',
                                style: TextStyle(color: CampusTheme.error),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _ExtraForm extends StatefulWidget {
  const _ExtraForm({
    required this.api,
    required this.path,
    required this.categories,
    required this.types,
    this.row,
  });
  final ApiClient api;
  final String path;
  final bool categories;
  final List<Map<String, dynamic>> types;
  final Map<String, dynamic>? row;
  @override
  State<_ExtraForm> createState() => _ExtraFormState();
}

class _ExtraFormState extends State<_ExtraForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title, _body, _place;
  String? _type, _error;
  DateTime? _event, _expiry;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    final row = widget.row;
    _title = TextEditingController(
      text: field(row, widget.categories ? 'nombre' : 'titulo'),
    );
    _body = TextEditingController(
      text: field(row, widget.categories ? 'descripcion' : 'contenido'),
    );
    _place = TextEditingController(text: field(row, 'lugar'));
    if (row != null) {
      _type = field(nested(row, 'tipoEvento'), 'id');
      _event = DateTime.tryParse(field(row, 'fechaEvento'))?.toLocal();
      _expiry = DateTime.tryParse(field(row, 'expiraEn'))?.toLocal();
    }
    if (!widget.types.any((t) => field(t, 'id') == _type)) _type = null;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _place.dispose();
    super.dispose();
  }

  Future<void> _pick(bool event) async {
    final now = DateTime.now();
    final old = (event ? _event : _expiry) ?? now;
    final day = await showDatePicker(
      context: context,
      initialDate: old,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(old),
    );
    if (time == null || !mounted) return;
    final dt = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    setState(() {
      if (event) {
        _event = dt;
      } else {
        _expiry = dt;
      }
    });
  }

  Widget _dateField(bool event) {
    final date = event ? _event : _expiry;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        event ? 'Fecha del evento (opcional)' : 'Vencimiento (opcional)',
      ),
      subtitle: Text(
        date == null
            ? 'Sin fecha'
            : '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
      ),
      onTap: _busy ? null : () => _pick(event),
      trailing: date == null
          ? const Icon(Icons.calendar_today)
          : IconButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      if (event) {
                        _event = null;
                      } else {
                        _expiry = null;
                      }
                    }),
              icon: const Icon(Icons.clear),
            ),
    );
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = widget.categories
          ? <String, dynamic>{
              'nombre': _title.text.trim(),
              'descripcion': _body.text.trim(),
            }
          : <String, dynamic>{
              'titulo': _title.text.trim(),
              'contenido': _body.text.trim(),
              'tipoEventoId': _type,
              'lugar': _place.text.trim(),
              'fechaEvento': _event?.toUtc().toIso8601String(),
              if (widget.row == null ||
                  _expiry !=
                      DateTime.tryParse(field(widget.row, 'expiraEn'))
                          ?.toLocal())
                'expiraEn': _expiry?.toUtc().toIso8601String(),
            };
      if (widget.row == null) {
        await widget.api.post<Object?>(widget.path, body: data);
      } else {
        await widget.api.patch<Object?>(
          '${widget.categories ? '/categorias' : '/anuncios'}/${field(widget.row, 'id')}',
          body: data,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.from(e).fullMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _required(String? v) =>
      (v ?? '').trim().isEmpty ? 'Campo obligatorio' : null;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CampusTheme.paper,
    appBar: AppBar(
      title: Text(widget.row == null ? 'Nuevo registro' : 'Editar registro'),
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextFormField(
            controller: _title,
            enabled: !_busy,
            maxLength: widget.categories ? 60 : 150,
            decoration: managementInput(
              widget.categories ? 'Nombre' : 'Título',
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _body,
            enabled: !_busy,
            maxLength: widget.categories ? 1000 : 5000,
            maxLines: 5,
            decoration: managementInput(
              widget.categories ? 'Descripción' : 'Contenido',
            ),
            validator: _required,
          ),
          if (!widget.categories) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              isExpanded: true,
              decoration: managementInput('Tipo de evento'),
              items: widget.types
                  .map(
                    (t) => DropdownMenuItem(
                      value: field(t, 'id'),
                      child: Text(
                        field(t, 'nombre'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _busy ? null : (v) => setState(() => _type = v),
              validator: (v) => v == null ? 'Selecciona un tipo' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _place,
              enabled: !_busy,
              maxLength: 150,
              decoration: managementInput('Lugar (opcional)'),
            ),
            _dateField(true),
            _dateField(false),
          ],
          if (_error != null)
            Text(_error!, style: const TextStyle(color: CampusTheme.error)),
          const SizedBox(height: 16),
          ElevatedButton(
            style: CampusTheme.primaryButton,
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Guardando…' : 'Guardar'),
          ),
        ],
      ),
    ),
  );
}
