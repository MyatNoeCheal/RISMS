import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/kitchen_service.dart';
import '../../core/kitchen/qty.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../edit/edit_record_page.dart';
import '../format.dart';
import '../theme.dart';

/// Past kitchen purchases. Tap one to see its items, edit it, or delete it.
class KitchenHistoryView extends StatefulWidget {
  const KitchenHistoryView({super.key});

  @override
  State<KitchenHistoryView> createState() => _KitchenHistoryViewState();
}

class _KitchenHistoryViewState extends State<KitchenHistoryView> {
  List<KPurchaseRecord>? _rows;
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
    final rows = await AppScope.of(context).kitchenRepo.purchases();
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  Future<void> _open(KPurchaseRecord r) async {
    await showDialog<void>(context: context, builder: (_) => _KDialog(record: r));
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
          final r = rows[i];
          final sub = [r.date.substring(0, 16), if (r.supplier != null) r.supplier!].join(' · ');
          return ListTile(
            onTap: () => _open(r),
            title: Text(l.purchaseNo(r.id),
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    decoration: r.voided ? TextDecoration.lineThrough : null,
                    color: r.voided ? AppColors.muted : AppColors.navy)),
            subtitle: Text(sub),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (r.voided)
                Container(
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration:
                      BoxDecoration(color: AppColors.badBg, borderRadius: BorderRadius.circular(20)),
                  child: Text(l.voidedLabel,
                      style: const TextStyle(
                          color: AppColors.bad, fontWeight: FontWeight.w800, fontSize: 12)),
                ),
              Text('${ks(r.total)} Ks',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ]),
          );
        },
      ),
    );
  }
}

class _KDialog extends StatefulWidget {
  final KPurchaseRecord record;
  const _KDialog({required this.record});

  @override
  State<_KDialog> createState() => _KDialogState();
}

class _KDialogState extends State<_KDialog> {
  bool _busy = false;
  String? _error;

  Future<bool> _confirm(String title, String body, String action) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.bad),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _run(Future<void> Function(KitchenService) job, String done) async {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchen;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job(svc);
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on RuleException catch (e) {
      if (mounted) setState(() => _error = ruleMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit() async {
    final l = AppLocalizations.of(context);
    final app = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final r = widget.record;
    final date = DateTime.parse(r.date);
    final ok = await nav.push<bool>(MaterialPageRoute(
      builder: (_) => EditRecordPage(
        title: l.editTitle(l.purchaseNo(r.id)),
        subtitle: r.date.substring(0, 16),
        seeds: [
          for (final it in r.items) EditSeed(it.itemId, it.name, it.unit, it.buyQtyMilli, it.unitPrice),
        ],
        milli: true,
        showPrice: true,
        initialNote: r.note,
        loadChoices: () async => [
          for (final i in await app.kitchen.items())
            if (i.active) EditChoice(i.id, i.name, i.buyUnit),
        ],
        onSave: (lines, note) => app.kitchen.updatePurchase(
          purchaseId: r.id,
          date: date,
          supplierId: r.supplierId,
          note: note,
          lines: [for (final x in lines) KPurchaseLine(x.id, x.qty, x.price)],
        ),
      ),
    ));
    if (ok == true && mounted) {
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(l.recordUpdated)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = widget.record;
    return AlertDialog(
      title: Text(l.purchaseNo(r.id)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text([r.date.substring(0, 16), if (r.supplier != null) r.supplier!].join(' · '),
                  style: const TextStyle(color: AppColors.muted)),
              if (r.voided)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(l.voidedLabel,
                      style: const TextStyle(color: AppColors.bad, fontWeight: FontWeight.w800)),
                ),
              const Divider(height: 20),
              for (final it in r.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text(it.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text('${fmtMilli(it.buyQtyMilli)} ${it.unit} × ${ks(it.unitPrice)}'),
                    SizedBox(
                      width: 80,
                      child: Text(ks(lineTotal(it.buyQtyMilli, it.unitPrice)),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
              const Divider(height: 20),
              Row(children: [
                Expanded(child: Text(l.total, style: const TextStyle(fontWeight: FontWeight.w800))),
                Text('${ks(r.total)} Ks', style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error!, style: const TextStyle(color: AppColors.bad)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy
              ? null
              : () async {
                  if (!await _confirm(l.deleteTitle(l.purchaseNo(r.id)), l.deleteRecordConfirm, l.delete) ||
                      !mounted) {
                    return;
                  }
                  await _run((s) => s.deletePurchase(r.id), l.recordDeleted);
                },
          style: TextButton.styleFrom(foregroundColor: AppColors.bad),
          child: Text(l.delete),
        ),
        if (!r.voided) TextButton(onPressed: _busy ? null : _edit, child: Text(l.editBtn)),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.close)),
      ],
    );
  }
}