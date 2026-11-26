import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/kitchen_sales_service.dart';
import '../../core/kitchen/qty.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../format.dart';
import '../theme.dart';
import '../kitchen/loc_names.dart';
import '../widgets.dart';

String sectionName(AppLocalizations l, KLoc s) => locName(l, s);

/// Settings > Menu & recipes: the dishes that are sold, with their price and recipe.
class KitchenMenuView extends StatefulWidget {
  /// Only dishes of this section (BBQ mode); null = all.
  final KLoc? section;
  const KitchenMenuView({super.key, this.section});

  @override
  State<KitchenMenuView> createState() => _KitchenMenuViewState();
}

class _KitchenMenuViewState extends State<KitchenMenuView> {
  List<KMenuItem> _menu = const [];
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
    final all = await AppScope.of(context).kitchenSales.menu();
    final rows = [for (final m in all) if (widget.section == null || m.section == widget.section) m];
    if (!mounted) return;
    setState(() => _menu = rows);
  }

  Future<void> _run(Future<void> Function(KitchenSalesService) action) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action(AppScope.of(context).kitchenSales);
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    }
    await _reload();
  }

  Future<void> _edit(KMenuItem? m) async {
    await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => MenuEditPage(menu: m, only: widget.section)));
    await _reload();
  }

  Future<void> _confirmDelete(KMenuItem m) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteTitle(m.name)),
        content: Text(l.deleteConfirm),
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
    if (ok == true) await _run((s) => s.deleteMenu(m.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FilledButton(onPressed: () => _edit(null), child: Text(l.addMenuBtn)),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              itemCount: _menu.length,
              separatorBuilder: (context, i) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final m = _menu[i];
                return InkWell(
                  onTap: () => _edit(m),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(m.name,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: m.active ? AppColors.navy : AppColors.muted)),
                          Text(
                              '${sectionName(l, m.section)} · ${ks(m.price)} Ks · ${l.ingredientsCount(m.ingredients)}'
                              '${m.packing > 0 ? ' · ${l.packingShort(ks(m.packing))}' : ''}',
                              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                        ]),
                      ),
                      IconButton(
                        tooltip: l.delete,
                        icon: const Icon(Icons.delete_outline, color: AppColors.bad),
                        onPressed: () => _confirmDelete(m),
                      ),
                      Switch(value: m.active, onChanged: (v) => _run((s) => s.setMenuActive(m.id, v))),
                    ]),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _Ing {
  final KItem item;
  final int price; // Ks per buying unit
  final TextEditingController qty;
  _Ing(this.item, this.price, int qtyMilli)
      : qty = TextEditingController(text: qtyMilli > 0 ? editMilli(qtyMilli) : '');

  int get q => parseMilli(qty.text) ?? 0;
  int get cost => (q * price + item.factorMilli ~/ 2) ~/ item.factorMilli;
}

/// Add or edit a dish: name, section, price and its recipe (what ONE serving uses up).
class MenuEditPage extends StatefulWidget {
  final KMenuItem? menu;
  final KLoc? only; // fixes the section
  const MenuEditPage({super.key, this.menu, this.only});

  @override
  State<MenuEditPage> createState() => _MenuEditPageState();
}

class _MenuEditPageState extends State<MenuEditPage> {
  late final _name = TextEditingController(text: widget.menu?.name ?? '');
  late final _price = TextEditingController(text: widget.menu == null ? '' : '${widget.menu!.price}');
  late final _packing = TextEditingController(
      text: widget.menu == null || widget.menu!.packing == 0 ? '' : '${widget.menu!.packing}');
  late KLoc _section = widget.only ?? widget.menu?.section ?? KLoc.kitchen;
  final List<_Ing> _lines = [];
  List<KItem> _items = const [];
  final Map<int, int> _prices = {};
  bool _loaded = false;
  bool _started = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _packing.dispose();
    for (final x in _lines) {
      x.qty.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    final items = await app.kitchen.items();
    for (final i in items) {
      _prices[i.id] = await app.kitchenRepo.lastPrice(i.id);
    }
    final recipe = widget.menu == null ? const <KRecipeLine>[] : await app.kitchenSales.recipe(widget.menu!.id);
    if (!mounted) return;
    setState(() {
      _items = items;
      for (final r in recipe) {
        final it = items.where((i) => i.id == r.itemId);
        if (it.isNotEmpty) _lines.add(_Ing(it.first, _prices[r.itemId] ?? 0, r.qtyMilli));
      }
      _loaded = true;
    });
  }

  int get _cost => _lines.fold(0, (s, x) => s + x.cost);
  int get _priceValue => int.tryParse(_price.text.replaceAll(',', '').trim()) ?? 0;
  int get _packingValue => int.tryParse(_packing.text.replaceAll(',', '').trim()) ?? 0;

  Future<void> _addIngredient() async {
    final l = AppLocalizations.of(context);
    final used = _lines.map((x) => x.item.id).toSet();
    final choices = _items.where((i) => i.active && !used.contains(i.id)).toList();
    final picked = await showDialog<KItem>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.pickAnItem),
        children: [
          if (choices.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(l.kitchenItemsEmpty)),
          for (final i in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text('${i.name}  ·  ${i.useUnit}', style: const TextStyle(fontSize: 17)),
              ),
            ),
        ],
      ),
    );
    if (picked == null) return;
    setState(() => _lines.add(_Ing(picked, _prices[picked.id] ?? 0, 0)));
  }

  Future<void> _save() async {
    if (_saving) return;
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    try {
      final svc = app.kitchenSales;
      final int id;
      if (widget.menu == null) {
        id = await svc.addMenu(
            name: _name.text, section: _section, price: _priceValue, packing: _packingValue);
      } else {
        id = widget.menu!.id;
        await svc.updateMenu(
            id: id, name: _name.text, section: _section, price: _priceValue, packing: _packingValue);
      }
      await svc.setRecipe(id, [for (final x in _lines) KRecipeLine(x.item.id, x.q)]);
      nav.pop(true);
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.menu == null ? l.menuNew : l.menuEdit)),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(children: [
                Expanded(
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                    TextField(controller: _name, decoration: InputDecoration(labelText: l.menuName)),
                    const SizedBox(height: 12),
                    if (widget.only == null) ...[
                      Wrap(spacing: 8, children: [
                        for (final s in kDepartments)
                          PillChip(
                              label: sectionName(l, s),
                              selected: _section == s,
                              onTap: () => setState(() => _section = s)),
                      ]),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l.menuPrice),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _packing,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l.menuPacking, helperText: l.menuPackingHint),
                    ),
                    const SizedBox(height: 20),
                    Text(l.recipeTitle, style: Theme.of(context).textTheme.titleMedium),
                    if (_lines.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(l.recipeEmpty, style: const TextStyle(color: AppColors.muted)),
                      ),
                    for (final x in _lines)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(children: [
                          Expanded(
                            child: Text(x.item.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          SizedBox(
                            width: 120,
                            child: TextField(
                              controller: x.qty,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textAlign: TextAlign.right,
                              decoration: InputDecoration(suffixText: x.item.useUnit),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() {
                              _lines.remove(x);
                              x.qty.dispose();
                            }),
                          ),
                        ]),
                      ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(onPressed: _addIngredient, child: Text(l.recipeAdd)),
                    ),
                    const SizedBox(height: 16),
                    Text(l.recipeCost(ks(_cost)), style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (_priceValue > 0 && _cost > 0)
                      Text(l.recipeMargin(ks(_priceValue - _cost)),
                          style: const TextStyle(color: AppColors.muted)),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(onPressed: _saving ? null : _save, child: Text(l.save)),
                  ),
                ),
              ]),
            ),
    );
  }
}