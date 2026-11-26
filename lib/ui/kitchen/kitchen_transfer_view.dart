import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/qty.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../theme.dart';
import 'loc_names.dart';
import '../widgets.dart';

/// Move goods from the main WH to Kitchen or BBQ. Tap an item to enter the quantity.
class KitchenTransferView extends StatefulWidget {
  final VoidCallback onDone;
  const KitchenTransferView({super.key, required this.onDone});

  @override
  State<KitchenTransferView> createState() => _KitchenTransferViewState();
}

class _KitchenTransferViewState extends State<KitchenTransferView> {
  List<KStockRow> _rows = const [];
  final Map<int, int> _qty = {}; // item id -> thousandths in the use unit
  final _note = TextEditingController();
  KLoc _to = KLoc.kitchen;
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
      AppScope.of(context).kitchenRepo.stockRows().then((r) {
        if (!mounted) return;
        setState(() => _rows = [for (final x in r) if (x.whMilli > 0) x]);
      });
    }
  }

  String _where(AppLocalizations l) => locName(l, _to);

  Future<void> _edit(KStockRow r) async {
    final l = AppLocalizations.of(context);
    final cur = _qty[r.item.id];
    final ctrl = TextEditingController(text: cur == null ? '' : editMilli(cur));
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(r.item.name),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${l.locWh}: ${fmtMilli(r.whMilli)} ${r.item.useUnit}',
              style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 10),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l.qtyIn(r.item.useUnit)),
            onSubmitted: (v) => Navigator.pop(ctx, parseMilli(v) ?? 0),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.navy,
              side: const BorderSide(color: AppColors.teal, width: 1.5),
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            onPressed: () => Navigator.pop(ctx, r.whMilli),
            child: Text('${l.allCategories}  (${fmtMilli(r.whMilli)} ${r.item.useUnit})'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, parseMilli(ctrl.text) ?? 0), child: Text(l.ok)),
        ],
      ),
    );
    // not disposed here: the dialog is still animating out and its text field uses ctrl; a
    // controller with no listeners holds nothing that needs freeing
    if (value == null) return;
    setState(() {
      final v = value > r.whMilli ? r.whMilli : value;
      if (v <= 0) {
        _qty.remove(r.item.id);
      } else {
        _qty[r.item.id] = v;
      }
    });
  }

  Future<void> _save() async {
    if (_qty.isEmpty || _saving) return;
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final n = _qty.length;
    final where = _where(l);
    final note = _note.text.trim();
    setState(() => _saving = true);
    var saved = false;
    try {
      await app.kitchen.transfer(
        date: DateTime.now(),
        to: _to,
        lines: [for (final e in _qty.entries) KTransferLine(e.key, e.value)],
        note: note.isEmpty ? null : note,
      );
      messenger.showSnackBar(SnackBar(content: Text(l.kTransferSaved(n, where))));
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
    final shown = [for (final r in _rows) if (q.isEmpty || r.item.name.toLowerCase().contains(q)) r];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChipBar(children: [
        for (final loc in kTransferTargets)
          PillChip(label: locName(l, loc), selected: _to == loc, onTap: () => setState(() => _to = loc)),
      ]),
      const SizedBox(height: 8),
      Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              TextField(
                decoration: InputDecoration(hintText: l.searchItem, prefixIcon: const Icon(Icons.search)),
                onChanged: (v) => setState(() => _search = v),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: shown.isEmpty
                    ? Center(child: Text(l.noWhStock, style: const TextStyle(color: AppColors.muted)))
                    : ListView.separated(
                        itemCount: shown.length,
                        separatorBuilder: (context, i) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final r = shown[i];
                          final cur = _qty[r.item.id];
                          return ListTile(
                            onTap: () => _edit(r),
                            title: Text(r.item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('${l.locWh}: ${fmtMilli(r.whMilli)} ${r.item.useUnit}'),
                            trailing: cur == null
                                ? const Icon(Icons.add_circle_outline)
                                : Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                        color: AppColors.navy, borderRadius: BorderRadius.circular(20)),
                                    child: Text('${fmtMilli(cur)} ${r.item.useUnit}',
                                        style: const TextStyle(
                                            color: Colors.white, fontWeight: FontWeight.w800)),
                                  ),
                          );
                        },
                      ),
              ),
            ]),
          ),
        ),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(children: [
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l.noteOptional, hintText: l.noteHint),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _qty.isEmpty || _saving ? null : _save,
                child: Text(l.kMoveTo(_where(l))),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }
}