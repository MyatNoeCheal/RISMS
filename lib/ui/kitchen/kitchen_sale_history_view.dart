import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/kitchen_sales_service.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../edit/edit_record_page.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';

/// Past kitchen sales. Tap one to see its items, edit it, or delete it.
class KitchenSaleHistoryView extends StatefulWidget {
  final KLoc? section;
  const KitchenSaleHistoryView({super.key, this.section});

  @override
  State<KitchenSaleHistoryView> createState() => _KitchenSaleHistoryViewState();
}

class _KitchenSaleHistoryViewState extends State<KitchenSaleHistoryView> {
  List<KSaleRecord>? _rows;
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
    final rows = await AppScope.of(context).kitchenSalesRepo.sales(section: widget.section);
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  Future<void> _open(KSaleRecord r) async {
    await showDialog<void>(context: context, builder: (_) => _KSaleDialog(record: r));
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
          final sub = [
            r.date.substring(0, 16),
            if (r.takeAway) l.orderTakeAway,
            if ((r.note ?? '').isNotEmpty) r.note!,
          ].join(' · ');
          return ListTile(
            onTap: () => _open(r),
            title: Text(l.saleNo(r.id),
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

class _KSaleDialog extends StatefulWidget {
  final KSaleRecord record;
  const _KSaleDialog({required this.record});

  @override
  State<_KSaleDialog> createState() => _KSaleDialogState();
}

class _KSaleDialogState extends State<_KSaleDialog> {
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

  Future<void> _run(Future<void> Function(KitchenSalesService) job, String done) async {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchenSales;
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
    // the list may show only one section's dishes; edit the whole bill
    final all = await app.kitchenSalesRepo.sales();
    if (!mounted) return;
    final r = all.firstWhere((x) => x.id == widget.record.id, orElse: () => widget.record);
    final date = DateTime.parse(r.date);
    final take = ValueNotifier<bool>(r.takeAway);
    final ok = await nav.push<bool>(MaterialPageRoute(
      builder: (_) => EditRecordPage(
        title: l.editTitle(l.saleNo(r.id)),
        subtitle: r.date.substring(0, 16),
        seeds: [for (final it in r.items) EditSeed(it.menuId, it.name, '${ks(it.price)} Ks', it.qty)],
        initialNote: r.note,
        extra: ValueListenableBuilder<bool>(
          valueListenable: take,
          builder: (context, v, _) => ChipBar(children: [
            PillChip(label: l.orderEatIn, selected: !v, onTap: () => take.value = false),
            PillChip(label: l.orderTakeAway, selected: v, onTap: () => take.value = true),
          ]),
        ),
        loadChoices: () async => [
          for (final m in await app.kitchenSales.menu())
            if (m.active) EditChoice(m.id, m.name, '${ks(m.price)} Ks'),
        ],
        onSave: (lines, note) => app.kitchenSales.updateSale(
          saleId: r.id,
          date: date,
          note: note,
          takeAway: take.value,
          lines: [for (final x in lines) KSaleLine(x.id, x.qty)],
        ),
      ),
    ));
    take.dispose();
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
      title: Text(l.saleNo(r.id)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  [
                    r.date.substring(0, 16),
                    if (r.takeAway) l.orderTakeAway,
                    if ((r.note ?? '').isNotEmpty) r.note!,
                  ].join(' · '),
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
                    Text('${it.qty} × ${ks(it.price)}'),
                    SizedBox(
                      width: 80,
                      child: Text(ks(it.qty * it.price),
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
              if (r.serviceCharge > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(
                        child: Text(l.packingCharge, style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text(ks(r.serviceCharge), style: const TextStyle(fontWeight: FontWeight.w700)),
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
                  if (!await _confirm(l.deleteTitle(l.saleNo(r.id)), l.deleteRecordConfirm, l.delete) ||
                      !mounted) {
                    return;
                  }
                  await _run((s) => s.deleteSale(r.id), l.recordDeleted);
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