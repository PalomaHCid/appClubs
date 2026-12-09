import 'management_action_card.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../data/repositories/management_repository.dart';
import '../common/theme/campus_theme.dart';
import '../providers/clubs_provider.dart';
import 'management_widgets.dart';
import 'extras_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late final ManagementRepository _repo;
  late Future<List<List<Map<String, dynamic>>>> _future;
  bool _deletingClub = false;

  @override
  void initState() {
    super.initState();
    _repo = ManagementRepository(context.read<ApiClient>());
    _future = _load();
  }

  Future<List<List<Map<String, dynamic>>>> _load() =>
      Future.wait([_repo.clubs(), _repo.categories(), _repo.managers()]);
  Future<void> _refresh() async {
    if (!mounted) return;

    final next = _load();

    setState(() {
      _future = next;
    });

    try {
      await next;
    } catch (_) {
      /* FutureBuilder muestra el error. */
    }
  }

  Future<void> _open(Widget screen) async {
    final saved = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => screen));
    if (!mounted || saved != true) return;
    managementMessage(context, 'Cambios guardados correctamente.');
    await context.read<ClubsProvider>().refresh();
    if (mounted) await _refresh();
  }

  Future<void> _deleteClub(Map<String, dynamic> club) async {
    if (_deletingClub) return;

    final id = field(club, 'id');
    final name = field(club, 'nombre');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar club'),
        content: Text(
          '¿Estás seguro de que deseas eliminar $name?\n\n'
          'También se eliminarán sus integrantes y anuncios asociados. '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true || _deletingClub) return;

    setState(() {
      _deletingClub = true;
    });

    try {
      await _repo.deleteClub(id);

      if (!mounted) return;

      managementMessage(context, 'Club eliminado correctamente.');

      await context.read<ClubsProvider>().refresh();

      if (mounted) {
        await _refresh();
      }
    } catch (e) {
      if (!mounted) return;

      managementMessage(context, ApiException.from(e).fullMessage);
    } finally {
      if (mounted) {
        setState(() {
          _deletingClub = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      backgroundColor: CampusTheme.paper,
      appBar: AppBar(
        backgroundColor: CampusTheme.paper,
        foregroundColor: CampusTheme.ink,
        title: const Text('clubhub.', style: CampusTheme.logo),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: const TabBar(
          labelColor: CampusTheme.blue,
          indicatorColor: CampusTheme.blue,
          tabs: [
            Tab(text: 'Clubes'),
            Tab(text: 'Responsables'),
          ],
        ),
      ),
      body: FutureBuilder<List<List<Map<String, dynamic>>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: CampusTheme.blue),
            );
          }
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: ManagementError(error: snapshot.error!, retry: _refresh),
            );
          }
          final data = snapshot.requireData;
          final clubs = data[0], categories = data[1], managers = data[2];
          return TabBarView(
            children: [
              RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [
                    ManagementHeader(
                      label: 'CAMPUS / ADMINISTRACIÓN',
                      title: 'Gestionar clubes',
                      subtitle: '${clubs.length} clubes en el catálogo',
                    ),
                    ManagementActionCard(
                      icon: Icons.add,
                      title: 'Crear club',
                      subtitle: 'Agrega una comunidad al catálogo.',
                      primary: true,
                      onTap: categories.isEmpty
                          ? null
                          : () => _open(
                              _ClubForm(
                                repo: _repo,
                                categories: categories,
                                managers: managers,
                              ),
                            ),
                    ),
                    if (categories.isEmpty)
                      const Text(
                        'No hay categorías disponibles. No se puede crear un club.',
                        style: CampusTheme.body,
                      ),
                    const SizedBox(height: 10),
                    ManagementActionCard(
                      icon: Icons.category_outlined,
                      title: 'Categorías',
                      subtitle: 'Organiza los clubes por categoría.',
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ExtrasScreen(),
                          ),
                        );
                        if (mounted) await _refresh();
                      },
                    ),
                    const SizedBox(height: 16),
                    if (clubs.isEmpty)
                      const Text(
                        'No hay clubes registrados.',
                        style: CampusTheme.body,
                      ),
                    for (final club in clubs)
                      ManagementCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${field(club, 'codigo')} / ${field(nested(club, 'categoria'), 'nombre')}',
                              style: CampusTheme.editorialLabel,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              field(club, 'nombre'),
                              style: CampusTheme.cardTitle,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Responsable: ${nested(club, 'responsable') == null ? 'Sin asignar' : personName(nested(club, 'responsable'))}',
                              style: CampusTheme.body,
                            ),
                            Text(
                              '${field(club, 'totalAlumnos')} integrantes',
                              style: CampusTheme.caption,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Editar / asignar'),
                                onPressed: () => _open(
                                  _ClubForm(
                                    repo: _repo,
                                    categories: categories,
                                    managers: managers,
                                    club: club,
                                  ),
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ExtrasScreen(
                                    clubId: field(club, 'id'),
                                    clubName: field(club, 'nombre'),
                                    manage: true,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.campaign_outlined),
                              label: const Text('Anuncios'),
                            ),
                            TextButton.icon(
                              onPressed: _deletingClub
                                  ? null
                                  : () => _deleteClub(club),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.red,
                              ),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Eliminar'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [
                    ManagementHeader(
                      label: 'CAMPUS / ADMINISTRACIÓN',
                      title: 'Responsables',
                      subtitle: '${managers.length} responsables registrados',
                    ),
                    ManagementActionCard(
                      icon: Icons.person_add_alt_1,
                      title: 'Registrar responsable',
                      subtitle: 'Crea una cuenta y asigna un club.',
                      primary: true,
                      onTap: () =>
                          _open(_ManagerForm(repo: _repo, clubs: clubs)),
                    ),
                    const SizedBox(height: 16),
                    if (managers.isEmpty)
                      const Text(
                        'No hay responsables registrados.',
                        style: CampusTheme.body,
                      ),
                    for (final manager in managers)
                      ManagementCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              personName(manager),
                              style: CampusTheme.cardTitle,
                            ),
                            Text(
                              field(manager, 'correoPersonal'),
                              style: CampusTheme.body,
                            ),
                            Text(
                              nested(manager, 'club') == null
                                  ? 'Sin club asignado'
                                  : field(nested(manager, 'club'), 'nombre'),
                              style: CampusTheme.body,
                            ),
                            Text(
                              manager['activo'] == true
                                  ? 'Cuenta activa'
                                  : 'Cuenta inactiva',
                              style: CampusTheme.caption,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Editar responsable'),
                                onPressed: () => _open(
                                  _EditManagerForm(
                                    repo: _repo,
                                    manager: manager,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _ClubForm extends StatefulWidget {
  const _ClubForm({
    required this.repo,
    required this.categories,
    required this.managers,
    this.club,
  });
  final ManagementRepository repo;
  final List<Map<String, dynamic>> categories, managers;
  final Map<String, dynamic>? club;
  @override
  State<_ClubForm> createState() => _ClubFormState();
}

class _ClubFormState extends State<_ClubForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _code, _name, _description;
  String? _category;
  String _manager = '';
  String? _error;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    final club = widget.club;
    _code = TextEditingController(text: field(club, 'codigo'));
    _name = TextEditingController(text: field(club, 'nombre'));
    _description = TextEditingController(text: field(club, 'descripcion'));
    if (club != null) {
      final cat = field(nested(club, 'categoria'), 'id');
      if (widget.categories.any((c) => field(c, 'id') == cat)) _category = cat;
      _manager = field(nested(club, 'responsable'), 'id');
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final originalManager = widget.club == null
        ? ''
        : field(nested(widget.club!, 'responsable'), 'id');
    try {
      await widget.repo.saveClub(
        widget.club == null ? null : field(widget.club, 'id'),
        {
          if (widget.club == null) 'codigo': _code.text.trim().toUpperCase(),
          'nombre': _name.text.trim(),
          'descripcion': _description.text.trim(),
          'categoriaId': _category,
          if (widget.club == null || originalManager != _manager)
            'responsableId': _manager.isEmpty ? null : _manager,
        },
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.from(e).fullMessage;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.club == null
        ? ''
        : field(nested(widget.club!, 'responsable'), 'id');
    final options = widget.managers
        .where(
          (m) =>
              field(m, 'id') == current ||
              (m['activo'] == true && nested(m, 'club') == null),
        )
        .toList();
    final optionIds = options.map((m) => field(m, 'id')).toSet();
    return Scaffold(
      backgroundColor: CampusTheme.paper,
      appBar: AppBar(
        backgroundColor: CampusTheme.paper,
        title: Text(widget.club == null ? 'Nuevo club' : 'Editar club'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text('DATOS DEL CLUB', style: CampusTheme.editorialLabel),
              const SizedBox(height: 16),
              TextFormField(
                controller: _code,
                enabled: !_busy && widget.club == null,
                decoration: managementInput('Código'),
                maxLength: 20,
                validator: (v) =>
                    RegExp(r'^[A-Z0-9-]+$')
                        .hasMatch((v ?? '').trim().toUpperCase())
                    ? null
                    : 'Usa letras, números o guiones',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                enabled: !_busy,
                decoration: managementInput('Nombre'),
                maxLength: 100,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Campo obligatorio' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                enabled: !_busy,
                decoration: managementInput('Descripción'),
                maxLines: 4,
                maxLength: 1000,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Campo obligatorio' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: managementInput('Categoría'),
                items: widget.categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: field(c, 'id'),
                        child: Text(
                          field(c, 'nombre'),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _busy ? null : (v) => setState(() => _category = v),
                validator: (v) => v == null ? 'Selecciona una categoría' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _manager,
                isExpanded: true,
                decoration: managementInput('Responsable'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Sin asignar')),
                  if (current.isNotEmpty && !optionIds.contains(current))
                    DropdownMenuItem(
                      value: current,
                      child: Text(
                        personName(nested(widget.club!, 'responsable')),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ...options.map(
                    (m) => DropdownMenuItem(
                      value: field(m, 'id'),
                      child: Text(
                        personName(m),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _manager = v ?? ''),
              ),
              const SizedBox(height: 10),
              const Text(
                'Solo se ofrecen responsables disponibles y el responsable actual.',
                style: CampusTheme.caption,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: CampusTheme.error)),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                style: CampusTheme.primaryButton,
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Guardando…' : 'Guardar club'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManagerForm extends StatefulWidget {
  const _ManagerForm({required this.repo, required this.clubs});
  final ManagementRepository repo;
  final List<Map<String, dynamic>> clubs;
  @override
  State<_ManagerForm> createState() => _ManagerFormState();
}

class _ManagerFormState extends State<_ManagerForm> {
  final _form = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{
    for (final key in [
      'nombre',
      'apellidoPaterno',
      'apellidoMaterno',
      'fechaNacimiento',
      'correoPersonal',
      'correoInstitucional',
      'boleta',
      'password',
    ])
      key: TextEditingController(),
  };
  String _club = '';
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _input(
    String key,
    String label, {
    bool optional = false,
    int? max,
    TextInputType? keyboard,
    bool password = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: _controllers[key],
      enabled: !_busy,
      maxLength: max,
      keyboardType: keyboard,
      obscureText: password,
      autocorrect: !password,
      enableSuggestions: !password,
      decoration: managementInput(label),
      validator: (v) {
        final text = v ?? '';
        if (!optional && text.trim().isEmpty) return 'Campo obligatorio';
        if (key == 'boleta' && !RegExp(r'^\d{10}$').hasMatch(text.trim())) {
          return 'Escribe 10 dígitos';
        }
        if (password && (text.length < 8 || utf8.encode(text).length > 72)) {
          return 'Mínimo 8 caracteres, máximo 72 bytes';
        }
        return null;
      },
    ),
  );
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (date != null && mounted) {
      _controllers['fechaNacimiento']!.text = date.toIso8601String().substring(
        0,
        10,
      );
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = <String, dynamic>{
        for (final entry in _controllers.entries)
          entry.key: entry.key == 'password'
              ? entry.value.text
              : entry.value.text.trim(),
      };
      for (final key in ['apellidoMaterno', 'correoInstitucional']) {
        if (data[key] == '') data[key] = null;
      }
      if (_club.isNotEmpty) data['clubId'] = _club;
      await widget.repo.registerManager(data);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.from(e).fullMessage;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CampusTheme.paper,
    appBar: AppBar(
      backgroundColor: CampusTheme.paper,
      title: const Text('Registrar responsable'),
    ),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const ManagementHeader(
              label: 'CAMPUS / ADMINISTRACIÓN',
              title: 'Nueva cuenta',
              subtitle: 'El usuario recibirá el rol de responsable. Puedes asignarle un club ahora o más adelante.',
            ),
            _input('nombre', 'Nombre', max: 80),
            _input('apellidoPaterno', 'Apellido paterno', max: 80),
            _input(
              'apellidoMaterno',
              'Apellido materno (opcional)',
              optional: true,
              max: 80,
            ),
            TextFormField(
              controller: _controllers['fechaNacimiento'],
              readOnly: true,
              enabled: !_busy,
              onTap: _pickDate,
              decoration: managementInput('Fecha de nacimiento (AAAA-MM-DD)'),
              validator: (v) =>
                  (v ?? '').isEmpty ? 'Selecciona una fecha' : null,
            ),
            const SizedBox(height: 12),
            _input(
              'correoPersonal',
              'Correo personal',
              keyboard: TextInputType.emailAddress,
            ),
            _input(
              'correoInstitucional',
              'Correo institucional (opcional)',
              optional: true,
              keyboard: TextInputType.emailAddress,
            ),
            _input(
              'boleta',
              'Boleta (10 dígitos)',
              max: 10,
              keyboard: TextInputType.number,
            ),
            _input('password', 'Contraseña', password: true),
            DropdownButtonFormField<String>(
              initialValue: _club,
              isExpanded: true,
              decoration: managementInput('Club asignado'),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('Asignar después'),
                ),
                ...widget.clubs
                    .where((c) => nested(c, 'responsable') == null)
                    .map(
                      (c) => DropdownMenuItem(
                        value: field(c, 'id'),
                        child: Text(
                          field(c, 'nombre'),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
              ],
              onChanged: _busy ? null : (v) => setState(() => _club = v ?? ''),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: CampusTheme.error)),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              style: CampusTheme.primaryButton,
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'Registrando…' : 'Registrar responsable'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _EditManagerForm extends StatefulWidget {
  const _EditManagerForm({required this.repo, required this.manager});
  final ManagementRepository repo;
  final Map<String, dynamic> manager;
  @override
  State<_EditManagerForm> createState() => _EditManagerFormState();
}

class _EditManagerFormState extends State<_EditManagerForm> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fields = {
      for (final key in [
        'nombre',
        'apellidoPaterno',
        'apellidoMaterno',
        'fechaNacimiento',
        'correoPersonal',
        'correoInstitucional',
        'boleta',
      ])
        key: TextEditingController(
          text: key == 'fechaNacimiento'
              ? field(widget.manager, key).split('T').first
              : field(widget.manager, key),
        ),
    };
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _input(
    String key,
    String label, {
    bool optional = false,
    bool email = false,
    int max = 80,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: _fields[key],
      enabled: !_busy,
      maxLength: max,
      keyboardType: email
          ? TextInputType.emailAddress
          : key == 'boleta'
          ? TextInputType.number
          : TextInputType.text,
      decoration: managementInput(label),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return optional ? null : 'Campo obligatorio';
        if (email && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
          return 'Correo inválido';
        }
        if (key == 'boleta' && !RegExp(r'^\d{10}$').hasMatch(text)) {
          return 'Escribe 10 dígitos';
        }
        return null;
      },
    ),
  );

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate:
          DateTime.tryParse(_fields['fechaNacimiento']!.text) ??
          DateTime(now.year - 20),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (mounted && date != null) {
      _fields['fechaNacimiento']!.text = date.toIso8601String().substring(
        0,
        10,
      );
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final data = <String, dynamic>{
      for (final e in _fields.entries) e.key: e.value.text.trim(),
    };
    for (final key in ['apellidoMaterno', 'correoInstitucional']) {
      if (data[key] == '') data[key] = null;
    }
    if ((data['correoPersonal'] as String).toLowerCase() !=
        field(widget.manager, 'correoPersonal').toLowerCase()) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cambiar correo de acceso'),
          content: const Text(
            'El responsable deberá iniciar sesión con el nuevo correo. Se invalidará su sesión y cualquier código de recuperación pendiente. Verifica que el correo le pertenezca.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true || _busy) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repo.updateManager(field(widget.manager, 'id'), data);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.from(e).fullMessage;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CampusTheme.paper,
    appBar: AppBar(
      backgroundColor: CampusTheme.paper,
      title: const Text('Editar responsable'),
    ),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const ManagementHeader(
              label: 'CAMPUS / ADMINISTRACIÓN',
              title: 'Datos del responsable',
              subtitle: 'Actualiza la información de la cuenta.',
            ),
            _input('nombre', 'Nombre'),
            _input('apellidoPaterno', 'Apellido paterno'),
            _input(
              'apellidoMaterno',
              'Apellido materno (opcional)',
              optional: true,
            ),
            TextFormField(
              controller: _fields['fechaNacimiento'],
              readOnly: true,
              enabled: !_busy,
              onTap: _pickDate,
              decoration: managementInput('Fecha de nacimiento'),
              validator: (v) =>
                  (v ?? '').isEmpty ? 'Selecciona una fecha' : null,
            ),
            const SizedBox(height: 12),
            _input('correoPersonal', 'Correo personal', email: true, max: 120),
            _input(
              'correoInstitucional',
              'Correo institucional (opcional)',
              optional: true,
              email: true,
              max: 120,
            ),
            _input('boleta', 'Boleta', max: 10),
            Text(
              'Club: ${nested(widget.manager, 'club') == null ? 'Sin asignar' : field(nested(widget.manager, 'club'), 'nombre')}',
              style: CampusTheme.body,
            ),
            const Text(
              'Para cambiar el club asignado, utiliza la sección Clubes.',
              style: CampusTheme.caption,
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: CampusTheme.error)),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              style: CampusTheme.primaryButton,
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'Guardando…' : 'Guardar cambios'),
            ),
          ],
        ),
      ),
    ),
  );
}
