import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/ledger/ledger.dart';
import '../../core/repo/catalog_repo.dart';
import '../../core/services/inventory_service.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../format.dart';
import '../theme.dart';

class _Line {
  final ProductInfo product;
  final int lastCost;
  final TextEditingController qty = TextEditingController();
  late final TextEditingController cost;

  _Line(this.product, this.lastCost) {
    cost = TextEditingController(text: lastCost > 0 ? '$lastCost' : '');
  }

  static int _num(String s) => int.tryParse(s.replaceAll(',', '').trim()) ?? 0;
  int get q => _num(qty.text);
  int get c => _num(cost.text);

  void dispose() {
    qty.dispose();
    cost.dispose();
  }
}

/// Record stock bought from a supplier. It goes into WH.
class PurchaseView extends StatefulWidget {
  final VoidCallback onDone;
  const PurchaseView({super.key, required this.onDone});

  @override
  State<PurchaseView> createState() => _PurchaseViewState();
}

class _PurchaseViewState extends State<PurchaseView> {
  final _supplier = TextEditingController();
  final _note = TextEditingController();
  final List<_Line> _lines = [];
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _supplier.dispose();
    _note.dispose();
    for (final x in _lines) {
      x.dispose();
    }
    super.dispose();
  }

  int get _total => _lines.fold(0, (s, x) => s + x.q * x.c);
  int get _units => _lines.fold(0, (s, x) => s + x.q);
  int get _products => _lines.where((x) => x.q > 0).length;

  Future<void> _addProduct() async {
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final all = await app.catalog.products();
    if (!mounted) return;
    final used = _lines.map((x) => x.product.id).toSet();
    final choices = all.where((p) => !used.contains(p.id)).toList();
    final picked = await showDialog<ProductInfo>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.pickAProduct),
        children: [
          for (final p in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, p),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(p.label, style: const TextStyle(fontSize: 17)),
              ),
            ),
        ],
      ),
    );
    if (picked == null) return;
    final last = await app.inventory.latestCost(app.db, picked.id);
    if (!mounted) return;
    setState(() => _lines.add(_Line(picked, last)));
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d == null) return;
    final now = DateTime.now();
    setState(() => _date = DateTime(d.year, d.month, d.day, now.hour, now.minute));
  }

  Future<void> _save() async {
    if (_saving) return;
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    var saved = false;
    try {
      final lines = [
        for (final x in _lines)
          if (x.q > 0) PurchaseLine(x.product.id, x.q, x.c),
      ];
      if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
      final name = _supplier.text.trim();
      final supplierId = name.isEmpty ? null : await app.inventory.findOrCreateSupplier(name);
      final note = _note.text.trim();
      await app.inventory.recordPurchase(
        date: _date,
        lines: lines,
        supplierId: supplierId,
        note: note.isEmpty ? null : note,
      );
      messenger.showSnackBar(SnackBar(content: Text(l.purchaseSaved)));
      saved = true;
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (saved && mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final form = Column(
      children: [
        LayoutBuilder(builder: (context, c) {
          final supplier = TextField(
            controller: _supplier,
            decoration: InputDecoration(labelText: l.supplier),
          );
          final date = InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: InputDecoration(labelText: l.date),
              child: Text(ymd(_date), style: const TextStyle(fontSize: 16)),
            ),
          );
          final note = TextField(
            controller: _note,
            decoration: InputDecoration(labelText: l.note, hintText: l.optional),
          );
          if (c.maxWidth >= 700) {
            return Row(children: [
              Expanded(flex: 3, child: supplier),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: date),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: note),
            ]);
          }
          return Column(children: [
            supplier,
            const SizedBox(height: 10),
            date,
            const SizedBox(height: 10),
            note,
          ]);
        }),
        const SizedBox(height: 12),
        Expanded(child: _linesCard(context)),
      ],
    );

    final totalCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.total.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            Text('${ks(_total)} Ks',
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(l.purchaseSummary(_products, _units),
                style: const TextStyle(color: AppColors.muted)),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(l.savePurchase),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(onPressed: widget.onDone, child: Text(l.cancel)),
            ),
          ],
        ),
      ),
    );

    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 900) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: form),
            const SizedBox(width: 16),
            SizedBox(width: 320, child: totalCard),
          ],
        );
      }
      return Column(children: [
        Expanded(flex: 3, child: form),
        const SizedBox(height: 12),
        SizedBox(height: 260, child: totalCard),
      ]);
    });
  }

  Widget _linesCard(BuildContext context) {
    final l = AppLocalizations.of(context);
    final label = Theme.of(context).textTheme.labelSmall;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(l.colProduct, style: label)),
              SizedBox(width: 90, child: Text(l.colQty, textAlign: TextAlign.right, style: label)),
              const SizedBox(width: 10),
              SizedBox(width: 110, child: Text(l.colUnitCost, textAlign: TextAlign.right, style: label)),
              SizedBox(width: 110, child: Text(l.colLineTotal, textAlign: TextAlign.right, style: label)),
            ]),
            const Divider(),
            Expanded(
              child: ListView(
                children: [
                  for (final x in _lines) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(x.product.label,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              if (x.lastCost > 0)
                                Text(l.lastCost(ks(x.lastCost)),
                                    style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: x.qty,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.right,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: x.cost,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.right,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        SizedBox(
                          width: 110,
                          child: Text(ks(x.q * x.c),
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    ),
                    const Divider(height: 1),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(onPressed: _addProduct, child: Text(l.addProduct)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}