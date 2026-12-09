import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../data/models/user_model.dart';
import '../../common/theme/campus_theme.dart';
import '../../providers/auth_provider.dart';
import 'profile_edit_screen.dart';
import 'preferences_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _background = Color(0xFFF6F8FC);
  static const _soft = Color(0xFFE8EEFF);
  static const _border = Color(0xFFE2E8F0);
  final _picker = ImagePicker();
  bool _busy = false;

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      _message(ApiException.from(e).fullMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(ImageSource source) => _run(() async {
    final auth = context.read<AuthProvider>();
    final uid = auth.uid;
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (file == null || !mounted || auth.uid != uid) return;
    if (await file.length() > 2 * 1024 * 1024) {
      _message('La imagen debe pesar como máximo 2 MB. Elige otra fotografía.');
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted || auth.uid != uid) return;
    // El servidor valida el contenido real: JPG, PNG o WEBP.
    await auth.uploadAvatar(bytes, file.name);
    if (mounted && auth.isAuthenticated && auth.uid == uid) {
      _message('Fotografía actualizada correctamente.');
    }
  });

  Future<bool> _confirm(String title, String description, String action) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            title: Text(title),
            content: Text(description),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  action,
                  style: const TextStyle(color: CampusTheme.error),
                ),
              ),
            ],
          ),
        ) ==
        true;
  }

  Future<void> _remove() async {
    if (_busy) return;
    if (!await _confirm(
          'Eliminar fotografía',
          'Tu perfil volverá a mostrar tus iniciales.',
          'Eliminar',
        ) ||
        !mounted) {
      return;
    }
    await _run(() async {
      final auth = context.read<AuthProvider>();
      final uid = auth.uid;
      await auth.removeAvatar();
      if (mounted && auth.isAuthenticated && auth.uid == uid) {
        _message('Fotografía eliminada.');
      }
    });
  }

  Future<void> _deleteAccount() async {
    if (_busy) return;

    final confirmed = await _confirm(
      'Desactivar cuenta',
      'Tu cuenta quedará desactivada y perderás el acceso. '
          'Los registros históricos se conservarán.',
      'Desactivar',
    );

    if (!mounted || !confirmed) return;

    await _run(() async {
      await context.read<AuthProvider>().deleteAccount();

      if (mounted) {
        context.go(AppRoutes.login);
      }
    });
  }

  Future<void> _logout() async {
    if (_busy) return;
    if (!await _confirm(
          'Cerrar sesión',
          '¿Deseas salir de ClubHub?',
          'Cerrar sesión',
        ) ||
        !mounted) {
      return;
    }
    await _run(() async {
      await context.read<AuthProvider>().logout();
      if (mounted) context.go(AppRoutes.login);
    });
  }

  Future<void> _refresh() =>
      _run(() => context.read<AuthProvider>().loadProfile());

  Future<void> _edit({bool password = false}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ProfileEditScreen(password: password)),
    );
    if (mounted && saved == true) {
      _message(password ? 'Contraseña actualizada.' : 'Perfil actualizado.');
    }
  }

  Widget _card(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _border),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );

  Widget _action(
    IconData icon,
    String title,
    VoidCallback action, {
    bool destructive = false,
    bool enabled = true,
  }) {
    final color = destructive ? CampusTheme.error : CampusTheme.blue;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: !_busy && enabled,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: destructive ? const Color(0xFFFEF2F2) : _soft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: destructive ? color : CampusTheme.ink,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: CampusTheme.muted),
      onTap: !_busy && enabled ? action : null,
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.isEmpty
        ? 'CH'
        : parts.take(2).map((p) => p.characters.first).join().toUpperCase();
  }

  Widget _portrait(UserModel user) {
    final url = user.avatarUrl?.trim() ?? '';
    final fallback = Center(
      child: Text(
        _initials(user.fullName),
        style: const TextStyle(
          color: CampusTheme.blue,
          fontSize: 42,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        ClipOval(
          child: Container(
            width: 116,
            height: 116,
            color: _soft,
            child: url.isEmpty
                ? fallback
                : Image.network(
                    url,
                    key: ValueKey(url),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => fallback,
                  ),
          ),
        ),
        Material(
          color: CampusTheme.blue,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: 'Cambiar fotografía',
            onPressed: _busy ? null : () => _pick(ImageSource.gallery),
            icon: const Icon(Icons.photo_camera_outlined, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: CampusTheme.editorialLabel),
        const SizedBox(height: 5),
        SelectableText(
          value.isEmpty ? 'No disponible' : value,
          style: const TextStyle(
            color: CampusTheme.ink,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().profile;
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        title: Text('clubhub.', style: CampusTheme.logo.copyWith(fontSize: 30)),
        leading: IconButton(
          tooltip: 'Regresar',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _busy
              ? null
              : () {
                  if (context.canPop()) context.pop();
                },
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar perfil',
            onPressed: _busy ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: user == null
                ? Center(
                    child: TextButton(
                      onPressed: _busy ? null : _refresh,
                      child: const Text('Reintentar cargar perfil'),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      children: [
                        if (_busy)
                          const LinearProgressIndicator(
                            color: CampusTheme.blue,
                          ),
                        const Text(
                          'CAMPUS / MI CUENTA',
                          style: CampusTheme.editorialLabel,
                        ),
                        const SizedBox(height: 14),
                        _card([
                          Center(
                            child: Column(
                              children: [
                                _portrait(user),
                                const SizedBox(height: 16),
                                Text(
                                  user.fullName.isEmpty
                                      ? 'Usuario ClubHub'
                                      : user.fullName,
                                  textAlign: TextAlign.center,
                                  style: CampusTheme.headline.copyWith(
                                    fontSize: 25,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _soft,
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: Text(
                                    user.role.label,
                                    style: const TextStyle(
                                      color: CampusTheme.blue,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Comunidad ESCOM · IPN',
                                  style: CampusTheme.caption,
                                ),
                              ],
                            ),
                          ),
                        ]),
                        const SizedBox(height: 22),
                        const Text(
                          'FOTOGRAFÍA DE PERFIL',
                          style: CampusTheme.editorialLabel,
                        ),
                        const SizedBox(height: 10),
                        _card([
                          _action(
                            Icons.camera_alt_outlined,
                            'Tomar fotografía',
                            () => _pick(ImageSource.camera),
                          ),
                          const Divider(color: _border),
                          _action(
                            Icons.photo_library_outlined,
                            'Seleccionar de galería',
                            () => _pick(ImageSource.gallery),
                          ),
                          if (user.avatarUrl?.trim().isNotEmpty == true) ...[
                            const Divider(color: _border),
                            _action(
                              Icons.delete_outline,
                              'Eliminar fotografía',
                              _remove,
                              destructive: true,
                            ),
                          ],
                        ]),
                        const SizedBox(height: 22),
                        const Text(
                          'MI INFORMACIÓN',
                          style: CampusTheme.editorialLabel,
                        ),
                        const SizedBox(height: 10),
                        _card([
                          _info('CORREO PERSONAL', user.email),
                          const Divider(color: _border),
                          _info(
                            'CORREO INSTITUCIONAL',
                            user.institutionalEmail,
                          ),
                          const Divider(color: _border),
                          _info('TIPO DE USUARIO', user.role.label),
                        ]),
                        const SizedBox(height: 22),
                        const Text(
                          'CONFIGURACIÓN DE CUENTA',
                          style: CampusTheme.editorialLabel,
                        ),
                        const SizedBox(height: 10),
                        _card([
                          _action(
                            Icons.edit_outlined,
                            'Editar información personal',
                            () => _edit(),
                          ),
                          const Divider(color: _border),
                          _action(
                            Icons.lock_outline,
                            'Cambiar contraseña',
                            () => _edit(password: true),
                          ),
                          const Divider(color: _border),
                          _action(Icons.settings_outlined, 'Preferencias', () {
                            Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => const PreferencesScreen(),
                              ),
                            );
                          }),
                        ]),
                        const SizedBox(height: 18),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _logout,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: CampusTheme.error,
                            backgroundColor: Colors.white,
                            minimumSize: const Size(0, 52),
                            side: const BorderSide(color: _border),
                          ),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Cerrar sesión'),
                        ),
                        const SizedBox(height: 20),
                        if ([
                          'student',
                          'estudiante',
                        ].contains(user.role.name.toLowerCase())) ...[
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _deleteAccount,
                            icon: const Icon(Icons.person_remove_outlined),
                            label: const Text('Desactivar cuenta'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: CampusTheme.error,
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                        const Text(
                          'HECHO PARA LA COMUNIDAD ESCOM',
                          textAlign: TextAlign.center,
                          style: CampusTheme.caption,
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
