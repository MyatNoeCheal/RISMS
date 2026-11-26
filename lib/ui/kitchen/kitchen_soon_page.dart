import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Placeholder for kitchen screens that come in a later step (sales, reports).
class KitchenSoonPage extends StatelessWidget {
  final String title;
  const KitchenSoonPage({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(l.kitchenSoon, style: const TextStyle(color: AppColors.muted)),
      ]),
    );
  }
}