import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../format.dart';
import '../settings/kitchen_menu_view.dart' show sectionName;
import '../theme.dart';
import '../widgets.dart';
import 'loc_names.dart';

/// Pick dishes and servings. Saving uses up the recipes from the section that sells each dish.
class KitchenNewSaleView extends StatefulWidget {
  final VoidCallback onSaved;
  /// Fixes the section (BBQ mode); null shows the Kitchen / BBQ chips.
  final KLoc? only;
  const KitchenNewSaleView({super.key, required this.onSaved, this.only});

  @override
  State<KitchenNewSaleView> createState() => _KitchenNewSaleViewState();
}

class _KitchenNewSaleViewState extends State<KitchenNewSaleView> {
  List<KMenuItem>? _menu;
  final Map<int, int> _qty = {}; // menu id -> servings
  final _note = TextEditingController();
  late KLoc _section = widget.only ?? KLoc.kitchen;
  bool _started = false;
  bool _saving = false;
  bool _takeAway = false; // eat in (default) or take away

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
      AppScope.of(context).kitchenSales.menu().then((m) {
        if (mounted) setState(() => _menu = [for (final x in m) if (x.active) x]);
      });
    }
  }

  void _add(KMenuItem m, int d) => setState(() {
        final v = (_qty[m.id] ?? 0) + d;
        if (v <= 0) {
          _qty.remove(m.id);
        } else {
          _qty[m.id] = v;
        }
      });

  int get _total {
    var t = 0;
    for (final m in _menu ?? const <KMenuItem>[]) {
      t += (_qty[m.id] ?? 0) * m.price;
    }
    return t;
  }

  /// Packing service charge: each dish's packing price per serving, only on a take-away bill.
  int get _packing {
    if (!_takeAway) return 0;
    var t = 0;
    for (final m in _menu ?? const <KMenuItem>[]) {
      t += (_qty[m.id] ?? 0) * m.packing;
    }
    return t;
  }

  int get _servings => _qty.values.fold(0, (a, b) => a + b);

  Future<void> _save() async {
    if (_qty.isEmpty || _saving) return;
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final note = _note.text.trim();
    setState(() => _saving = true);
    var saved = false;
    try {
      await app.kitchenSales.recordSale(
        date: DateTime.now(),
        lines: [for (final e in _qty.entries) KSaleLine(e.key, e.value)],
        note: note.isEmpty ? null : note,
        takeAway: _takeAway,
      );
      messenger.showSnackBar(SnackBar(content: Text(l.saleSaved)));
      saved = true;
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (saved && mounted) widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final menu = _menu;
    if (menu == null) return const Center(child: CircularProgressIndicator());
    if (menu.isEmpty) {
      return Center(
          child: Text(l.menuEmpty, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)));
    }
    final shown = [for (final m in menu) if (m.section == _section) m];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChipBar(children: [
        PillChip(label: l.orderEatIn, selected: !_takeAway, onTap: () => setState(() => _takeAway = false)),
        PillChip(label: l.orderTakeAway, selected: _takeAway, onTap: () => setState(() => _takeAway = true)),
      ]),
      const SizedBox(height: 8),
      if (widget.only == null) ...[
        ChipBar(children: [
          for (final s in kDepartments)
            PillChip(label: sectionName(l, s), selected: _section == s, onTap: () => setState(() => _section = s)),
        ]),
        const SizedBox(height: 8),
      ],
      Expanded(
        child: shown.isEmpty
            ? Center(child: Text(l.menuEmpty, style: const TextStyle(color: AppColors.muted)))
            : Card(
                child: ListView.separated(
                  padding: const EdgeInsets.all(8),
                  itemCount: shown.length,
                  separatorBuilder: (context, i) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final m = shown[i];
                    final n = _qty[m.id] ?? 0;
                    return ListTile(
                      title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      subtitle: Text(_takeAway && m.packing > 0
                          ? '${ks(m.price)} Ks + ${l.packingShort(ks(m.packing))}'
                          : '${ks(m.price)} Ks'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (n > 0) ...[
                          IconButton.outlined(onPressed: () => _add(m, -1), icon: const Icon(Icons.remove)),
                          SizedBox(
                            width: 36,
                            child: Text('$n',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          ),
                        ],
                        IconButton.filled(onPressed: () => _add(m, 1), icon: const Icon(Icons.add)),
                      ]),
                    );
                  },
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
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.servingsCount(_servings), style: const TextStyle(color: AppColors.muted)),
                  if (_packing > 0)
                    Text('${l.packingCharge}: ${ks(_packing)} Ks',
                        style: const TextStyle(color: AppColors.muted)),
                  Text('${ks(_total + _packing)} Ks',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                ]),
              ),
              FilledButton(onPressed: _qty.isEmpty || _saving ? null : _save, child: Text(l.saveSale)),
            ]),
          ]),
        ),
      ),
    ]);
  }
}