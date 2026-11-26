import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/qty.dart';
import '../../core/ledger/ledger.dart' show ymd;
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../format.dart';
import '../theme.dart';

class _Line {
  final KItem item;
  final TextEditingController qty = TextEditingController();
  final TextEditingController price;
  _Line(this.item, int last) : price = TextEditingController(text: last > 0 ? '$last' : '');

  int get q => parseMilli(qty.text) ?? 0;
  int get p => int.tryParse(price.text.replaceAll(',', '').trim()) ?? 0;
  int get total => lineTotal(q, p);

  void dispose() {
    qty.dispose();
    price.dispose();
  }
}

/// Record kitchen goods bought from a supplier. Quantities are in the buying unit; the stock
/// is kept in the use unit.
class KitchenPurchaseView extends StatefulWidget {
  final VoidCallback onDone;
  const KitchenPurchaseView({super.key, required this.onDone});

  @override
  State<KitchenPurchaseView> createState() => _KitchenPurchaseViewState();
}

class _KitchenPurchaseViewState extends State<KitchenPurchaseView> {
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

  int get _total => _lines.fold(0, (s, x) => s + x.total);

  Future<void> _addItem() async {
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final all = (await app.kitchen.items()).where((i) => i.active).toList();
    if (!mounted) return;
    final used = _lines.map((x) => x.item.id).toSet();
    final choices = all.where((i) => !used.contains(i.id)).toList();
    final picked = await showDialog<KItem>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.pickAnItem),
        children: [
          if (choices.isEmpty)
            Padding(padding: const EdgeInsets.all(20), child: Text(l.kitchenItemsEmpty)),
          for (final i in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text('${i.name}  ·  ${i.buyUnit}', style: const TextStyle(fontSize: 17)),
              ),
            ),
        ],
      ),
    );
    if (picked == null) return;
    final last = await app.kitchenRepo.lastPrice(picked.id);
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
          if (x.q > 0) KPurchaseLine(x.item.id, x.q, x.p),
      ];
      if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
      final name = _supplier.text.trim();
      final supplierId = name.isEmpty ? null : await app.inventory.findOrCreateSupplier(name);
      final note = _note.text.trim();
      await app.kitchen.recordPurchase(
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

  Widget _lineCard(_Line x, AppLocalizations l) {
    final it = x.item;
    final useQty = toUseMilli(x.q, it.factorMilli);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(it.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                _lines.remove(x);
                x.dispose();
              }),
            ),
          ]),
          if (!it.sameUnit)
            Text(l.itemConversion(it.buyUnit, it.useUnit, fmtMilli(it.factorMilli)),
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: x.qty,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: l.qtyIn(it.buyUnit)),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: x.price,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l.pricePer(it.buyUnit)),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(children: [
              Expanded(
                child: Text(
                  x.q > 0 && !it.sameUnit ? l.intoStock(fmtMilli(useQty), it.useUnit) : '',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
              Text('${ks(x.total)} Ks',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final head = LayoutBuilder(builder: (context, c) {
      final supplier = TextField(
          controller: _supplier, decoration: InputDecoration(labelText: l.supplier));
      final date = InkWell(
        onTap: _pickDate,
        child: InputDecorator(
          decoration: InputDecoration(labelText: l.date),
          child: Text(ymd(_date), style: const TextStyle(fontSize: 16)),
        ),
      );
      final note = TextField(
          controller: _note, decoration: InputDecoration(labelText: l.note, hintText: l.optional));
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
    });

    return Column(children: [
      Expanded(
        child: ListView(children: [
          head,
          const SizedBox(height: 12),
          for (final x in _lines) _lineCard(x, l),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(onPressed: _addItem, child: Text(l.addItemLine)),
          ),
          const SizedBox(height: 12),
        ]),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.total.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                Text('${ks(_total)} Ks',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              ]),
            ),
            FilledButton(onPressed: _saving ? null : _save, child: Text(l.savePurchase)),
          ]),
        ),
      ),
    ]);
  }
}