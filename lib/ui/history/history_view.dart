import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/repo/history_repo.dart';
import '../../core/services/inventory_service.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../edit/edit_record_page.dart';
import '../format.dart';
import '../theme.dart';

/// Past sales or purchases. Tap one to see its items, edit it, or delete it.
class HistoryView extends StatefulWidget {
  final bool sales; // true = sales, false = purchases
  const HistoryView({super.key, required this.sales});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  List<HistoryRecord>? _rows;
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
    final repo = AppScope.of(context).history;
    final rows = widget.sales ? await repo.sales() : await repo.purchases();
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  Future<void> _open(HistoryRecord r) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _RecordDialog(record: r, sales: widget.sales),
    );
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
          final title = widget.sales ? l.saleNo(r.id) : l.purchaseNo(r.id);
          final sub = [r.date.substring(0, 16), if ((r.detail ?? '').isNotEmpty) r.detail!].join(' · ');
          return ListTile(
            onTap: () => _open(r),
            title: Text(title,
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

class _RecordDialog extends StatefulWidget {
  final HistoryRecord record;
  final bool sales;
  const _RecordDialog({required this.record, required this.sales});

  @override
  State<_RecordDialog> createState() => _RecordDialogState();
}

class _RecordDialogState extends State<_RecordDialog> {
  bool _busy = false;
  String? _error;

  Future<bool> _confirm(String title, String body, String action, {bool danger = true}) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.bad) : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _run(Future<String?> Function(InventoryService) job) async {
    final l = AppLocalizations.of(context);
    final inv = AppScope.of(context).inventory;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final message = await job(inv);
      if (!mounted) return;
      Navigator.pop(context);
      if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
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
    final sales = widget.sales;
    final date = DateTime.parse(r.date);
    final ok = await nav.push<bool>(MaterialPageRoute(
      builder: (_) => EditRecordPage(
        title: l.editTitle(sales ? l.saleNo(r.id) : l.purchaseNo(r.id)),
        subtitle: r.date.substring(0, 16),
        seeds: [for (final it in r.items) EditSeed(it.productId, it.label, '', it.quantity, it.price)],
        showPrice: true,
        showNote: !sales,
        initialNote: r.note,
        loadChoices: () async => [
          for (final p in await app.catalog.products()) EditChoice(p.id, p.label, '', sales ? p.price : 0),
        ],
        onSave: (lines, note) async {
          if (sales) {
            await app.inventory.updateSale(
                saleId: r.id,
                date: date,
                payment: r.detail ?? 'Cash',
                lines: [for (final x in lines) SaleLine(x.id, x.qty, x.price)]);
          } else {
            await app.inventory.updatePurchase(
                purchaseId: r.id,
                date: date,
                supplierId: r.supplierId,
                note: note,
                lines: [for (final x in lines) PurchaseLine(x.id, x.qty, x.price)]);
          }
        },
      ),
    ));
    if (ok == true && mounted) {
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(l.recordUpdated)));
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    if (!await _confirm(l.deleteTitle(widget.sales ? l.saleNo(widget.record.id) : l.purchaseNo(widget.record.id)),
            l.deleteRecordConfirm, l.delete) ||
        !mounted) {
      return;
    }
    final id = widget.record.id;
    await _run((inv) async {
      if (widget.sales) {
        final res = await inv.deleteSale(id);
        return res.onCountedDay ? l.countStale : l.recordDeleted;
      }
      await inv.deletePurchase(id);
      return l.recordDeleted;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = widget.record;
    return AlertDialog(
      title: Text(widget.sales ? l.saleNo(r.id) : l.purchaseNo(r.id)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text([r.date.substring(0, 16), if ((r.detail ?? '').isNotEmpty) r.detail!].join(' · '),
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
                    Expanded(child: Text(it.label, style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text('${it.quantity} × ${ks(it.price)}'),
                    SizedBox(
                      width: 90,
                      child: Text(ks(it.quantity * it.price),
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
          onPressed: _busy ? null : _delete,
          style: TextButton.styleFrom(foregroundColor: AppColors.bad),
          child: Text(l.delete),
        ),
        if (!r.voided) TextButton(onPressed: _busy ? null : _edit, child: Text(l.editBtn)),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.close)),
      ],
    );
  }
}