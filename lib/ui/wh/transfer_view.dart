import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/ledger/ledger.dart';
import '../../core/repo/catalog_repo.dart';
import '../../core/services/inventory_service.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../theme.dart';

/// Move stock from WH to Sale. Quick buttons set a common quantity.
class TransferView extends StatefulWidget {
  final VoidCallback onDone;
  const TransferView({super.key, required this.onDone});

  @override
  State<TransferView> createState() => _TransferViewState();
}

class _TransferViewState extends State<TransferView> {
  List<ProductInfo> _products = const [];
  Map<int, int> _wh = const {};
  Map<int, int> _sale = const {};
  final Map<int, int> _qty = {}; // product id -> units to move
  final _note = TextEditingController();
  String _search = '';
  bool _started = false;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final products = await app.catalog.products();
    final wh = await Ledger.stockMap(app.db, Loc.wh);
    final sale = await Ledger.stockMap(app.db, Loc.sale);
    if (!mounted) return;
    setState(() {
      _products = products;
      _wh = wh;
      _sale = sale;
    });
  }

  void _set(int id, int value) {
    final max = _wh[id] ?? 0;
    final v = value.clamp(0, max);
    setState(() {
      if (v == 0) {
        _qty.remove(id);
      } else {
        _qty[id] = v;
      }
    });
  }

  int get _units => _qty.values.fold(0, (a, b) => a + b);

  Future<void> _save() async {
    if (_qty.isEmpty || _saving) return;
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final units = _units;
    final note = _note.text.trim();
    setState(() => _saving = true);
    var saved = false;
    try {
      await app.inventory.transfer(
        date: DateTime.now(),
        lines: [for (final e in _qty.entries) TransferLine(e.key, e.value)],
        note: note.isEmpty ? null : note,
      );
      messenger.showSnackBar(SnackBar(content: Text(l.transferSaved(units))));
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
    final q = _search.trim().toLowerCase();
    final shown =
        _products.where((p) => q.isEmpty || p.label.toLowerCase().contains(q)).toList();

    final listCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: l.searchProduct,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: shown.length,
                separatorBuilder: (context, i) => const Divider(height: 1),
                itemBuilder: (context, i) => _row(context, shown[i]),
              ),
            ),
          ],
        ),
      ),
    );

    final summaryCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.summary, style: Theme.of(context).textTheme.labelSmall),
            const Divider(),
            Expanded(
              child: ListView(
                children: [
                  for (final p in _products)
                    if (_qty.containsKey(p.id))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(p.name, style: const TextStyle(fontSize: 16)),
                            Text('${_qty[p.id]}',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                ],
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l.totalUnits, style: Theme.of(context).textTheme.labelSmall),
                Text('$_units',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l.noteOptional, hintText: l.noteHint),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _qty.isEmpty || _saving ? null : _save,
                child: Text(l.moveToSale),
              ),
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
            Expanded(child: listCard),
            const SizedBox(width: 16),
            SizedBox(width: 340, child: summaryCard),
          ],
        );
      }
      return Column(children: [
        Expanded(flex: 3, child: listCard),
        const SizedBox(height: 12),
        Expanded(flex: 2, child: summaryCard),
      ]);
    });
  }

  Future<void> _editQty(ProductInfo p) async {
    final l = AppLocalizations.of(context);
    final cur = _qty[p.id] ?? 0;
    final ctrl = TextEditingController(text: cur == 0 ? '' : '$cur');
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(p.label),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l.quantity),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v.trim()) ?? 0),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text.trim()) ?? 0),
            child: Text(l.ok),
          ),
        ],
      ),
    );
    // not disposed here: the dialog is still animating out and its text field uses ctrl; a
    // controller with no listeners holds nothing that needs freeing
    if (value != null) _set(p.id, value);
  }

  Widget _row(BuildContext context, ProductInfo p) {
    final l = AppLocalizations.of(context);
    final wh = _wh[p.id] ?? 0;
    final sale = _sale[p.id] ?? 0;
    final cur = _qty[p.id] ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(l.whToSale(wh, sale),
                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            ],
          ),
        ),
        if (wh == 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
                color: AppColors.badBg, borderRadius: BorderRadius.circular(20)),
            child: Text(l.noWhStock,
                style: const TextStyle(
                    color: AppColors.bad, fontWeight: FontWeight.w800, fontSize: 12)),
          )
        else ...[
          IconButton.outlined(
              onPressed: () => _set(p.id, cur - 1), icon: const Icon(Icons.remove)),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _editQty(p),
            child: Container(
              width: 64,
              height: 44,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cur > 0 ? AppColors.teal : AppColors.borderStrong),
                color: cur > 0 ? AppColors.tealSoft : null,
              ),
              child: Text('$cur',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
          ),
          IconButton.outlined(onPressed: () => _set(p.id, cur + 1), icon: const Icon(Icons.add)),
        ],
      ]),
    );
  }
}