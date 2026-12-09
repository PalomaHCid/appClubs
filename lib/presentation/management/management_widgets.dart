import '../common/widgets/campus_animations.dart';

import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../common/theme/campus_theme.dart';

String field(Map<String, dynamic>? row, String key) =>
    row?[key]?.toString() ?? '';
Map<String, dynamic>? nested(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is Map<String, dynamic> ? value : null;
}

String personName(Map<String, dynamic>? row) => [
  'nombre',
  'apellidoPaterno',
  'apellidoMaterno',
].map((key) => field(row, key)).where((part) => part.isNotEmpty).join(' ');

class ManagementCard extends StatelessWidget {
  const ManagementCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: CampusTheme.cream,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: CampusTheme.divider),
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class ManagementError extends StatelessWidget {
  const ManagementError({super.key, required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => ManagementCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ApiException.from(error).fullMessage,
          style: const TextStyle(color: CampusTheme.error),
        ),
        TextButton(onPressed: retry, child: const Text('Reintentar')),
      ],
    ),
  );
}

class ManagementHeader extends StatelessWidget {
  const ManagementHeader({
    super.key,
    required this.label,
    required this.title,
    required this.subtitle,
  });
  final String label, title, subtitle;
  @override
  Widget build(BuildContext context) => CampusEntrance(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: CampusTheme.editorialLabel),
        const SizedBox(height: 8),
        Text(title, style: CampusTheme.headline),
        const SizedBox(height: 8),
        Text(subtitle, style: CampusTheme.body),
        const SizedBox(height: 20),
      ],
    ),
  );
}

InputDecoration managementInput(String label) => InputDecoration(
  labelText: label,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
  filled: true,
  fillColor: Colors.white,
);

void managementMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
