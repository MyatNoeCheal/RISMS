import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/qty.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../edit/edit_record_page.dart';
import '../theme.dart';
import '../widgets.dart';
import 'loc_names.dart';

/// Past WH -> Kitchen/BBQ/Staff moves. Tap one to edit or delete it.
class KitchenTransferHistoryView extends StatefulWidget {
  /// Only moves into this section (BBQ mode); null = all.
  final KLoc? to;
  const KitchenTransferHistoryView({super.key, this.to});

  @override
  State<KitchenTransferHistoryView> createState() => _KitchenTransferHistoryViewState();
}

class _KitchenTransferHistoryViewState extends State<KitchenTransferHistoryView> {
  List<KTransferRecord>? _rows;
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
    final all = await AppScope.of(context).kitchenRepo.transfers();
    final rows = [for (final t in all) if (widget.to == null || t.to == widget.to) t];
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  String _name(AppLocalizations l, KLoc loc) => locName(l, loc);

  Future<void> _open(KTransferRecord t) async {
    final l = AppLocalizations.of(context);
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.itemName),
        content: Text([
          t.date.substring(0, 16),
          '${l.locWh} → ${_name(l, t.to)}',
          '${fmtMilli(t.qtyMilli)} ${t.unit}',
          if ((t.note ?? '').isNotEmpty) t.note!,
        ].join('\n')),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.bad),
            onPressed: () => Navigator.pop(ctx, 'delete'),
            child: Text(l.delete),
          ),
          if (!t.voided) TextButton(onPressed: () => Navigator.pop(ctx, 'edit'), child: Text(l.editBtn)),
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

  Future<void> _delete(KTransferRecord t) async {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchen;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteTitle(t.itemName)),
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
      await svc.deleteTransfer(t.groupId);
      messenger.showSnackBar(SnackBar(content: Text(l.recordDeleted)));
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    }
    await _reload();
  }

  Future<void> _edit(KTransferRecord t) async {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchen;
    final messenger = ScaffoldMessenger.of(context);
    final dest = ValueNotifier<KLoc>(t.to);
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => EditRecordPage(
        title: l.editTitle(t.itemName),
        subtitle: '${t.date.substring(0, 16)} · ${l.locWh} → ${_name(l, t.to)}',
        seeds: [EditSeed(t.itemId, t.itemName, t.unit, t.qtyMilli)],
        milli: true,
        fixedLines: true,
        initialNote: t.note,
        extra: ValueListenableBuilder<KLoc>(
          valueListenable: dest,
          builder: (context, v, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.editDestination, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 6),
            ChipBar(children: [
              for (final loc in kTransferTargets)
                PillChip(label: _name(l, loc), selected: v == loc, onTap: () => dest.value = loc),
            ]),
          ]),
        ),
        onSave: (lines, note) => svc.updateTransfer(
            groupId: t.groupId, to: dest.value, qtyMilli: lines.first.qty, note: note),
      ),
    ));
    dest.dispose();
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
          final where = locName(l, t.to);
          return ListTile(
            onTap: () => _open(t),
            title: Text(t.itemName,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    decoration: t.voided ? TextDecoration.lineThrough : null,
                    color: t.voided ? AppColors.muted : AppColors.navy)),
            subtitle: Text([
              t.date.substring(0, 16),
              '${l.locWh} → $where',
              if ((t.note ?? '').isNotEmpty) t.note!,
            ].join(' · ')),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (t.voided)
                Container(
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration:
                      BoxDecoration(color: AppColors.badBg, borderRadius: BorderRadius.circular(20)),
                  child: Text(l.voidedLabel,
                      style: const TextStyle(
                          color: AppColors.bad, fontWeight: FontWeight.w800, fontSize: 12)),
                ),
              Text('${fmtMilli(t.qtyMilli)} ${t.unit}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ]),
          );
        },
      ),
    );
  }
}