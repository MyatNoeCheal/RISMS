import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/services/catalog_service.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../format.dart';
import '../theme.dart';

/// All products (including hidden ones) with add and edit.
class ProductsView extends StatefulWidget {
  const ProductsView({super.key});

  @override
  State<ProductsView> createState() => _ProductsViewState();
}

class _ProductsViewState extends State<ProductsView> {
  List<ProductRow> _rows = const [];
  List<NamedRow> _categories = const [];
  List<NamedRow> _sizes = const [];
  String _search = '';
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
    final svc = AppScope.of(context).manage;
    final rows = await svc.productRows();
    final cats = await svc.categoryRows();
    final sizes = await svc.sizeRows();
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _categories = cats;
      _sizes = sizes;
    });
  }

  Future<void> _edit(ProductRow? existing) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ProductDialog(existing: existing, categories: _categories, sizes: _sizes),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final q = _search.trim().toLowerCase();
    final shown = _rows
        .where((r) =>
            q.isEmpty || r.label.toLowerCase().contains(q) || r.categoryName.toLowerCase().contains(q))
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: l.searchProduct,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(onPressed: () => _edit(null), child: Text(l.addProduct)),
            ]),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: shown.length,
                separatorBuilder: (context, i) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = shown[i];
                  final muted = !r.active;
                  return InkWell(
                    onTap: () => _edit(r),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.label,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: muted ? AppColors.muted : AppColors.navy,
                                  )),
                              Text(r.categoryName,
                                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                            ],
                          ),
                        ),
                        if (muted)
                          Container(
                            margin: const EdgeInsets.only(right: 12),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                color: AppColors.border, borderRadius: BorderRadius.circular(20)),
                            child: Text(l.inactive,
                                style: const TextStyle(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12)),
                          ),
                        Text('${ks(r.price)} Ks',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        const Icon(Icons.chevron_right, color: AppColors.muted),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductDialog extends StatefulWidget {
  final ProductRow? existing;
  final List<NamedRow> categories;
  final List<NamedRow> sizes;
  const _ProductDialog({required this.existing, required this.categories, required this.sizes});

  @override
  State<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<_ProductDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _price =
      TextEditingController(text: widget.existing == null ? '' : '${widget.existing!.price}');
  late int? _category = widget.existing?.categoryId ?? _firstActive(widget.categories);
  late int? _size = widget.existing?.sizeId;
  late bool _active = widget.existing?.active ?? true;
  String? _error;
  bool _busy = false;

  static int? _firstActive(List<NamedRow> rows) {
    for (final r in rows) {
      if (r.active) return r.id;
    }
    return null;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final svc = AppScope.of(context).manage;
    final l = AppLocalizations.of(context);
    final category = _category;
    if (category == null) return;
    final price = int.tryParse(_price.text.replaceAll(',', '').trim()) ?? 0;
    final existing = widget.existing;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (existing == null) {
        await svc.addProduct(
            name: _name.text, categoryId: category, sizeId: _size, price: price);
      } else {
        await svc.updateProduct(
            id: existing.id, name: _name.text, categoryId: category, sizeId: _size, price: price);
        if (_active != existing.active) await svc.setProductActive(existing.id, _active);
      }
      if (mounted) Navigator.pop(context);
    } on RuleException catch (e) {
      if (mounted) setState(() => _error = ruleMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _busy) return;
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).manage;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteTitle(existing.label)),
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
    if (ok != true || !mounted) return;
    try {
      await svc.deleteProduct(existing.id);
      if (mounted) Navigator.pop(context);
    } on RuleException catch (e) {
      if (mounted) setState(() => _error = ruleMessage(l, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final existing = widget.existing;
    // hidden categories / sizes are not offered, except the one this product already uses
    final cats =
        widget.categories.where((c) => c.active || c.id == existing?.categoryId).toList();
    final sizes = widget.sizes.where((s) => s.active || s.id == existing?.sizeId).toList();

    return AlertDialog(
      title: Text(existing == null ? l.newProduct : l.editProduct),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                autofocus: existing == null,
                decoration: InputDecoration(labelText: l.productName),
              ),
              const SizedBox(height: 12),
              if (cats.isEmpty)
                Text(l.addCategoryFirst, style: const TextStyle(color: AppColors.bad))
              else
                DropdownButtonFormField<int>(
                  initialValue: _category,
                  decoration: InputDecoration(labelText: l.category),
                  items: [for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name))],
                  onChanged: (v) => setState(() => _category = v),
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _size,
                decoration: InputDecoration(labelText: l.size),
                items: [
                  DropdownMenuItem<int?>(value: null, child: Text(l.noSize)),
                  for (final s in sizes) DropdownMenuItem<int?>(value: s.id, child: Text(s.name)),
                ],
                onChanged: (v) => setState(() => _size = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.sellPrice),
              ),
              if (existing != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.active),
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!, style: const TextStyle(color: AppColors.bad)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (existing != null)
          TextButton(
            onPressed: _busy ? null : _delete,
            style: TextButton.styleFrom(foregroundColor: AppColors.bad),
            child: Text(l.delete),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: cats.isEmpty || _busy ? null : _save, child: Text(l.save)),
      ],
    );
  }
}