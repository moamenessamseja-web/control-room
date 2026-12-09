import 'package:flutter/material.dart';

import '../destinations.dart';
import '../strings.dart';

/// An honest empty state: says what the page will hold and which card brings it.
/// A blank screen would look like a bug; a fake dashboard would be a lie.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.destination});

  final AppDestination destination;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      children: [
        Icon(destination.selectedIcon, size: 48, color: theme.colorScheme.primary),
        const SizedBox(height: 16),
        Text(destination.label, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Chip(
            label: Text(S.planned),
            visualDensity: VisualDensity.compact,
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        const SizedBox(height: 16),
        Text(destination.hint, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}
