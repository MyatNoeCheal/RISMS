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
import '../widgets.dart';

/// Product grid on the left, cart on the right (stacked on a phone).
class NewSaleView extends StatefulWidget {
  const NewSaleView({super.key});

  @override
  State<NewSaleView> createState() => _NewSaleViewState();
}

class _NewSaleViewState extends State<NewSaleView> {
  List<CategoryInfo> _categories = const [];
  int? _catId; // null = all categories
  List<ProductInfo> _products = const [];
  Map<int, ProductInfo> _byId = {};
  Map<int, int> _stock = const {};
  final Map<int, int> _cart = {}; // product id -> quantity
  String _search = '';
  bool _saving = false;
  bool _started = false;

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
    final categories = await app.catalog.categories();
    final products = await app.catalog.products();
    final stock = await Ledger.stockMap(app.db, Loc.sale);
    if (!mounted) return;
    setState(() {
      _categories = categories;
      _products = products;
      _byId = {for (final p in products) p.id: p};
      _stock = stock;
    });
  }

  int get _total {
    var t = 0;
    for (final e in _cart.entries) {
      final p = _byId[e.key];
      if (p != null) t += p.price * e.value;
    }
    return t;
  }

  void _change(int id, int delta) {
    final next = (_cart[id] ?? 0) + delta;
    if (next > (_stock[id] ?? 0)) return; // cannot sell more than the Sale stock
    setState(() {
      if (next <= 0) {
        _cart.remove(id);
      } else {
        _cart[id] = next;
      }
    });
  }

  int get _itemCount => _cart.values.fold(0, (a, b) => a + b);

  /// Phone: the cart opens as a sheet from the bar at the bottom.
  Future<void> _openCart() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SizedBox(
          height: MediaQuery.sizeOf(ctx).height * 0.75,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: _CartPanel(
              lines: [
                for (final e in _cart.entries)
                  if (_byId[e.key] != null) MapEntry(_byId[e.key]!, e.value),
              ],
              total: _total,
              saving: _saving,
              onChange: (id, d) {
                _change(id, d);
                setSheet(() {});
                if (_cart.isEmpty && ctx.mounted) Navigator.pop(ctx);
              },
              onSave: () async {
                await _save();
                if (_cart.isEmpty && ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_cart.isEmpty || _saving) return;
    final app = AppScope.of(context);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await app.inventory.recordSale(
        date: DateTime.now(),
        lines: [for (final e in _cart.entries) SaleLine(e.key, e.value, _byId[e.key]!.price)],
      );
      _cart.clear();
      messenger.showSnackBar(SnackBar(content: Text(l.saleSaved)));
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final q = _search.trim().toLowerCase();
    final shown = _products
        .where((p) =>
            (_catId == null || p.categoryId == _catId) &&
            (q.isEmpty || p.label.toLowerCase().contains(q)))
        .toList();

    final catalogCard = Card(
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
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisExtent: 112,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemCount: shown.length,
                itemBuilder: (context, i) {
                  final p = shown[i];
                  return _ProductTile(
                    product: p,
                    stock: _stock[p.id] ?? 0,
                    inCart: _cart[p.id] ?? 0,
                    onTap: () => _change(p.id, 1),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    final cartCard = _CartPanel(
      lines: [
        for (final e in _cart.entries)
          if (_byId[e.key] != null) MapEntry(_byId[e.key]!, e.value),
      ],
      total: _total,
      saving: _saving,
      onChange: _change,
      onSave: _save,
    );

    void pick(int? id) => setState(() => _catId = id);

    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 1000) {
        // category list | items of that category | cart
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 190,
              child: _CategoryPanel(categories: _categories, selected: _catId, onSelect: pick),
            ),
            const SizedBox(width: 12),
            Expanded(child: catalogCard),
            const SizedBox(width: 12),
            SizedBox(width: 340, child: cartCard),
          ],
        );
      }
      return Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                PillChip(label: l.allCategories, selected: _catId == null, onTap: () => pick(null)),
                for (final cat in _categories)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: PillChip(
                        label: cat.name, selected: _catId == cat.id, onTap: () => pick(cat.id)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(child: catalogCard),
          const SizedBox(height: 10),
          _CartBar(count: _itemCount, total: _total, onTap: _openCart),
        ],
      );
    });
  }
}

/// Phone: one line at the bottom showing the cart size and total; tap to open the cart.
class _CartBar extends StatelessWidget {
  final int count;
  final int total;
  final VoidCallback onTap;
  const _CartBar({required this.count, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      color: count == 0 ? Colors.white : AppColors.navy,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Icon(Icons.shopping_cart_outlined,
                color: count == 0 ? AppColors.muted : Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                count == 0 ? l.cartEmpty : l.itemsCount(count),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: count == 0 ? AppColors.muted : Colors.white),
              ),
            ),
            if (count > 0) ...[
              Text('${ks(total)} Ks',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
              const SizedBox(width: 8),
              Text(l.viewCart,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const Icon(Icons.keyboard_arrow_up, color: Colors.white),
            ],
          ]),
        ),
      ),
    );
  }
}

class _CategoryPanel extends StatelessWidget {
  final List<CategoryInfo> categories;
  final int? selected;
  final ValueChanged<int?> onSelect;
  const _CategoryPanel({required this.categories, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
              child: Text(l.categories, style: Theme.of(context).textTheme.labelSmall),
            ),
            Expanded(
              child: ListView(
                children: [
                  _CategoryRow(
                      label: l.allCategories, selected: selected == null, onTap: () => onSelect(null)),
                  for (final c in categories)
                    _CategoryRow(
                        label: c.name, selected: selected == c.id, onTap: () => onSelect(c.id)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryRow({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: selected ? AppColors.navy : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.navy,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductTile extends StatelessWidget {
  final ProductInfo product;
  final int stock;
  final int inCart;
  final VoidCallback onTap;
  const _ProductTile({
    required this.product,
    required this.stock,
    required this.inCart,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final out = stock <= 0;
    final canAdd = inCart < stock;
    final picked = inCart > 0;
    return Material(
      color: picked ? AppColors.tealSoft : Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: picked ? AppColors.teal : AppColors.border),
      ),
      child: InkWell(
        onTap: canAdd ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (picked)
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: AppColors.teal,
                      child: Text('$inCart',
                          style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                ],
              ),
              Text(product.size ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted)),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(ks(product.price),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  Text(
                    out ? l.outOfStock : l.stockLabel(stock),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: out ? AppColors.bad : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartPanel extends StatelessWidget {
  final List<MapEntry<ProductInfo, int>> lines;
  final int total;
  final bool saving;
  final void Function(int id, int delta) onChange;
  final VoidCallback onSave;
  const _CartPanel({
    required this.lines,
    required this.total,
    required this.saving,
    required this.onChange,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.cart.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 8),
            Expanded(
              child: lines.isEmpty
                  ? Center(
                      child: Text(l.cartEmpty, style: const TextStyle(color: AppColors.muted)),
                    )
                  : ListView.separated(
                      itemCount: lines.length,
                      separatorBuilder: (context, i) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final p = lines[i].key;
                        final qty = lines[i].value;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.label,
                                        style: const TextStyle(fontWeight: FontWeight.w700)),
                                    Text(ks(p.price * qty),
                                        style: const TextStyle(color: AppColors.muted)),
                                  ],
                                ),
                              ),
                              IconButton.outlined(
                                onPressed: () => onChange(p.id, -1),
                                icon: const Icon(Icons.remove),
                              ),
                              SizedBox(
                                width: 40,
                                child: Center(
                                  child: Text('$qty',
                                      style: const TextStyle(
                                          fontSize: 18, fontWeight: FontWeight.w800)),
                                ),
                              ),
                              IconButton.outlined(
                                onPressed: () => onChange(p.id, 1),
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l.total.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                Text('${ks(total)} Ks',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: lines.isEmpty || saving ? null : onSave,
                child: Text(l.saveSale),
              ),
            ),
          ],
        ),
      ),
    );
  }
}