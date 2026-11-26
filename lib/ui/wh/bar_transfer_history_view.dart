import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/repo/history_repo.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../edit/edit_record_page.dart';
import '../theme.dart';

/// Past WH -> Sale moves of the Bar. Tap one to edit or delete it.
class BarTransferHistoryView extends StatefulWidget {
  const BarTransferHistoryView({super.key});

  @override
  State<BarTransferHistoryView> createState() => _BarTransferHistoryViewState();
}

class _BarTransferHistoryViewState extends State<BarTransferHistoryView> {
  List<TransferHistoryRecord>? _rows;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _reload();
    }
  }

  Future<void> _reload() async {
    final rows = await AppScope.of(context).history.transfers();
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  Future<void> _open(TransferHistoryRecord t) async {
    final l = AppLocalizations.of(context);
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.label),
        content: Text([
          t.date.substring(0, 16),
          '${l.locWh} → ${l.locSale}',
          '${t.quantity}',
          if ((t.note ?? '').isNotEmpty) t.note!,
        ].join('\n')),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.bad),
            onPressed: () => Navigator.pop(ctx, 'delete'),
            child: Text(l.delete),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx, 'edit'), child: Text(l.editBtn)),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'delete') {
      await _delete(t);
    } else if (action == 'edit') {
      await _edit(t);
    }
  }

  Future<void> _delete(TransferHistoryRecord t) async {
    final l = AppLocalizations.of(context);
    final inv = AppScope.of(context).inventory;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteTitle(t.label)),
        content: Text(l.deleteRecordConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.bad),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await inv.deleteTransfer(t.groupId);
      messenger.showSnackBar(SnackBar(content: Text(l.recordDeleted)));
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    }
    await _reload();
  }

  Future<void> _edit(TransferHistoryRecord t) async {
    final l = AppLocalizations.of(context);
    final inv = AppScope.of(context).inventory;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => EditRecordPage(
        title: l.editTitle(t.label),
        subtitle: '${t.date.substring(0, 16)} · ${l.locWh} → ${l.locSale}',
        seeds: [EditSeed(t.productId, t.label, '', t.quantity)],
        fixedLines: true,
        initialNote: t.note,
        onSave: (lines, note) =>
            inv.updateTransfer(groupId: t.groupId, quantity: lines.first.qty, note: note),
      ),
    ));
    if (ok == true) messenger.showSnackBar(SnackBar(content: Text(l.recordUpdated)));
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = _rows;
    if (rows == null) return const Center(child: CircularProgressIndicator());
    if (rows.isEmpty) {
      return Center(child: Text(l.noRecords, style: const TextStyle(color: AppColors.muted)));
    }
    return Card(
      child: ListView.separated(
        padding: const EdgeInsets.all(8),
        itemCount: rows.length,
        separatorBuilder: (context, i) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final t = rows[i];
          return ListTile(
            onTap: () => _open(t),
            title: Text(t.label, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text([
              t.date.substring(0, 16),
              '${l.locWh} → ${l.locSale}',
              if ((t.note ?? '').isNotEmpty) t.note!,
            ].join(' · ')),
            trailing: Text('${t.quantity}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          );
        },
      ),
    );
  }
}