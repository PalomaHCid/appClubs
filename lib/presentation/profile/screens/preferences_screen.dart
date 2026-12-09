import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/storage/preferences_storage.dart';
import '../../common/theme/campus_theme.dart';
import '../../providers/preferences_provider.dart';
import '../../providers/reminders_provider.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    final reminders = context.watch<RemindersProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('Preferencias'),
        backgroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Personaliza tu catálogo.',
                  style: CampusTheme.sectionTitle,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Los cambios se guardan para tu cuenta en este dispositivo.',
                  style: CampusTheme.body,
                ),
                const SizedBox(height: 20),
                if (prefs.busy)
                  const LinearProgressIndicator(color: CampusTheme.blue),
                if (prefs.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      prefs.error!,
                      style: const TextStyle(color: CampusTheme.error),
                    ),
                  ),
                Card(
                  color: Colors.white,
                  child: Column(
                    children: [
                      PopupMenuButton<ClubSort>(
                        enabled: !prefs.busy,
                        initialValue: prefs.value.sort,
                        onSelected: (value) async {
                          await prefs.setSort(value);
                        },
                        itemBuilder: (_) => ClubSort.values
                            .map(
                              (v) =>
                                  PopupMenuItem(value: v, child: Text(v.label)),
                            )
                            .toList(),
                        child: ListTile(
                          leading: const Icon(
                            Icons.sort,
                            color: CampusTheme.blue,
                          ),
                          title: const Text('Orden predeterminado'),
                          subtitle: Text(prefs.value.sort.label),
                          trailing: const Icon(Icons.expand_more),
                        ),
                      ),
                      const Divider(height: 1),
                      PopupMenuButton<ClubView>(
                        enabled: !prefs.busy,
                        initialValue: prefs.value.view,
                        onSelected: (value) async {
                          await prefs.setView(value);
                        },
                        itemBuilder: (_) => ClubView.values
                            .map(
                              (v) =>
                                  PopupMenuItem(value: v, child: Text(v.label)),
                            )
                            .toList(),
                        child: ListTile(
                          leading: const Icon(
                            Icons.view_module_outlined,
                            color: CampusTheme.blue,
                          ),
                          title: const Text('Visualización'),
                          subtitle: Text(prefs.value.view.label),
                          trailing: const Icon(Icons.expand_more),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: prefs.busy
                      ? null
                      : () async {
                          await prefs.reset();
                        },
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Restablecer preferencias del catálogo'),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Recordatorios de eventos',
                  style: CampusTheme.sectionTitle,
                ),
                const SizedBox(height: 8),
                Card(
                  color: Colors.white,
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(
                          Icons.notifications_outlined,
                          color: CampusTheme.blue,
                        ),
                        title: const Text('Recordatorios automáticos'),
                        subtitle: const Text(
                          'Programa avisos de tus clubes al sincronizar. Desactivar cancela los avisos.',
                        ),
                        value: reminders.enabled,
                        onChanged: reminders.busy
                            ? null
                            : (v) async {
                                await reminders.setEnabled(v);
                              },
                      ),
                      const Divider(height: 1),
                      PopupMenuButton<int>(
                        enabled: !reminders.busy && reminders.enabled,
                        initialValue: reminders.minutes,
                        onSelected: (v) async {
                          await reminders.setMinutes(v);
                        },
                        itemBuilder: (_) => [5, 15, 30, 60]
                            .map(
                              (v) => PopupMenuItem(
                                value: v,
                                child: Text('$v minutos antes'),
                              ),
                            )
                            .toList(),
                        child: ListTile(
                          leading: const Icon(
                            Icons.schedule,
                            color: CampusTheme.blue,
                          ),
                          title: const Text('Anticipación de los avisos'),
                          subtitle: Text('${reminders.minutes} minutos antes'),
                          trailing: const Icon(Icons.expand_more),
                        ),
                      ),
                    ],
                  ),
                ),
                if (reminders.busy)
                  const LinearProgressIndicator(color: CampusTheme.blue),
                if (reminders.error != null)
                  Text(
                    reminders.error!,
                    style: const TextStyle(color: CampusTheme.error),
                  ),
                OutlinedButton.icon(
                  onPressed: reminders.busy || !reminders.enabled
                      ? null
                      : () async {
                          await reminders.testNotification();
                        },
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Probar notificación'),
                ),
                const SizedBox(height: 8),

                OutlinedButton.icon(
                  onPressed: reminders.busy
                      ? null
                      : () async {
                          final ok = await reminders
                              .requestExactRemindersPermission();

                          if (!context.mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Alarmas exactas autorizadas.'
                                    : reminders.error ??
                                          'No se concedió el permiso.',
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.alarm),
                  label: const Text('Autorizar alarmas exactas'),
                ),

                const SizedBox(height: 8),

                OutlinedButton.icon(
                  onPressed: reminders.busy || !reminders.enabled
                      ? null
                      : () async {
                          final ok = await reminders
                              .testScheduledNotification();

                          if (!context.mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Notificación programada en 10 segundos.'
                                    : reminders.error ??
                                          'No se pudo programar la prueba.',
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Probar alarma en 10 segundos'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
