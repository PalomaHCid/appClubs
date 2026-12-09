import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/storage/preferences_storage.dart';
import '../../common/theme/campus_theme.dart';
import '../../providers/preferences_provider.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(title: const Text('Preferencias'), backgroundColor: Colors.white),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('Personaliza tu catálogo.', style: CampusTheme.sectionTitle),
          const SizedBox(height: 8),
          const Text('Los cambios se guardan para tu cuenta en este dispositivo.', style: CampusTheme.body),
          const SizedBox(height: 20),
          if (prefs.busy) const LinearProgressIndicator(color: CampusTheme.blue),
          if (prefs.error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(prefs.error!, style: const TextStyle(color: CampusTheme.error))),
          Card(color: Colors.white, child: Column(children: [
            PopupMenuButton<ClubSort>(
              enabled: !prefs.busy, initialValue: prefs.value.sort,
              onSelected: (value) async { await prefs.setSort(value); },
              itemBuilder: (_) => ClubSort.values.map((v) => PopupMenuItem(value: v, child: Text(v.label))).toList(),
              child: ListTile(leading: const Icon(Icons.sort, color: CampusTheme.blue), title: const Text('Orden predeterminado'), subtitle: Text(prefs.value.sort.label), trailing: const Icon(Icons.expand_more)),
            ),
            const Divider(height: 1),
            PopupMenuButton<ClubView>(
              enabled: !prefs.busy, initialValue: prefs.value.view,
              onSelected: (value) async { await prefs.setView(value); },
              itemBuilder: (_) => ClubView.values.map((v) => PopupMenuItem(value: v, child: Text(v.label))).toList(),
              child: ListTile(leading: const Icon(Icons.view_module_outlined, color: CampusTheme.blue), title: const Text('Visualización'), subtitle: Text(prefs.value.view.label), trailing: const Icon(Icons.expand_more)),
            ),
          ])),
          const SizedBox(height: 16),
          OutlinedButton.icon(onPressed: prefs.busy ? null : () async { await prefs.reset(); }, icon: const Icon(Icons.restart_alt), label: const Text('Restablecer preferencias')),
        ]),
      ))),
    );
  }
}
