import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/seed/sample_data.dart';
import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Settings > General: fill every module with example records to look around.
class SampleDataCard extends StatefulWidget {
  const SampleDataCard({super.key});

  @override
  State<SampleDataCard> createState() => _SampleDataCardState();
}

class _SampleDataCardState extends State<SampleDataCard> {
  bool _busy = false;

  Future<void> _load() async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final db = AppScope.of(context).db;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.sampleConfirm),
        content: Text(l.sampleBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.sampleBtn)),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final added = await loadSampleData(db);
      messenger.showSnackBar(SnackBar(content: Text(added ? l.sampleDone : l.sampleAlready)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.sampleTitle.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 8),
          Text(l.sampleBody, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _busy ? null : _load, child: Text(l.sampleBtn)),
        ]),
      ),
    );
  }
}