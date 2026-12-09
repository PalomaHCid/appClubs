import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../providers/auth_provider.dart';
import '../../common/theme/campus_theme.dart';
import '../../management/management_widgets.dart';

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key, this.password = false});
  final bool password;
  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController(),
      _last = TextEditingController(),
      _second = TextEditingController(),
      _email = TextEditingController(),
      _old = TextEditingController(),
      _new = TextEditingController(),
      _confirm = TextEditingController();
  DateTime? _date;
  bool _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    final p = context.read<AuthProvider>().profile;
    if (p != null) {
      _first.text = p.firstName;
      _last.text = p.lastName;
      _second.text = p.secondLastName;
      _email.text = p.institutionalEmail;
      _date = p.birthDate;
    }
  }

  @override
  void dispose() {
    for (final c in [_first, _last, _second, _email, _old, _new, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  String _dateText(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  Future<void> _pick() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime(now.year - 18),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (d != null && mounted) setState(() => _date = d);
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (widget.password) {
        await auth.changePassword(_old.text, _new.text);
      } else {
        await auth.editProfile({
          'nombre': _first.text.trim(),
          'apellidoPaterno': _last.text.trim(),
          'apellidoMaterno': _second.text.trim(),
          'correoInstitucional': _email.text.trim(),
          if (_date != null) 'fechaNacimiento': _dateText(_date!),
        });
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.from(e).fullMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _input(
    TextEditingController c,
    String title, {
    bool secret = false,
    bool required = true,
    int? limit,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: c,
      enabled: !_busy,
      obscureText: secret,
      autocorrect: !secret,
      enableSuggestions: !secret,
      maxLength: limit,
      decoration: managementInput(title),
      validator:
          validator ??
          ((v) => required && (v ?? '').trim().isEmpty
              ? 'Campo obligatorio'
              : null),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CampusTheme.paper,
    appBar: AppBar(
      title: Text(widget.password ? 'Cambiar contraseña' : 'Editar perfil'),
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (widget.password) ...[
            _input(_old, 'Contraseña actual', secret: true),
            _input(
              _new,
              'Nueva contraseña',
              secret: true,
              validator: (v) =>
                  (v ?? '').length < 8 ? 'Mínimo 8 caracteres' : null,
            ),
            _input(
              _confirm,
              'Confirmar contraseña',
              secret: true,
              validator: (v) =>
                  v != _new.text ? 'Las contraseñas no coinciden' : null,
            ),
          ] else ...[
            _input(_first, 'Nombre', limit: 80),
            _input(_last, 'Apellido paterno', limit: 80),
            _input(
              _second,
              'Apellido materno (opcional)',
              required: false,
              limit: 80,
            ),
            _input(_email, 'Correo institucional (opcional)', required: false),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Fecha de nacimiento'),
              subtitle: Text(_date == null ? 'Sin fecha' : _dateText(_date!)),
              trailing: const Icon(Icons.calendar_today),
              onTap: _busy ? null : _pick,
            ),
            const Text(
              'El correo de acceso, la boleta y el rol no se modifican aquí.',
              style: CampusTheme.caption,
            ),
          ],
          if (_error != null)
            Text(_error!, style: const TextStyle(color: CampusTheme.error)),
          const SizedBox(height: 16),
          ElevatedButton(
            style: CampusTheme.primaryButton,
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Guardando…' : 'Guardar cambios'),
          ),
        ],
      ),
    ),
  );
}
