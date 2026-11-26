import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/errors.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/qty.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/rule_messages.dart';
import '../kitchen/loc_names.dart';
import '../theme.dart';
import '../widgets.dart';

const _quickUnits = [
  'packet', 'pcs', 'stick', 'kg', 'pound', 'ပိဿာ', 'ကျပ်သား', 'bottle', 'box', 'bunch', 'bag', 'liter',
];

/// Kitchen ingredients and supplies: add, edit units, hide, delete.
class KitchenItemsView extends StatefulWidget {
  const KitchenItemsView({super.key});

  @override
  State<KitchenItemsView> createState() => _KitchenItemsViewState();
}

class _KitchenItemsViewState extends State<KitchenItemsView> {
  List<KItem> _items = const [];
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
    final rows = await AppScope.of(context).kitchen.items();
    if (!mounted) return;
    setState(() => _items = rows);
  }

  Future<void> _run(Future<void> Function() action) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } on RuleException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ruleMessage(l, e))));
    }
    await _reload();
  }

  Future<void> _edit(KItem? item) async {
    final svc = AppScope.of(context).kitchen;
    final r = await showDialog<_ItemForm>(context: context, builder: (_) => _ItemDialog(item: item));
    if (r == null) return;
    await _run(() => item == null
        ? svc.addItem(
            name: r.name,
            kind: r.kind,
            buyUnit: r.buy,
            useUnit: r.use,
            factorMilli: r.factor,
            general: r.general)
        : svc.updateItem(
            id: item.id,
            name: r.name,
            kind: r.kind,
            buyUnit: r.buy,
            useUnit: r.use,
            factorMilli: r.factor,
            general: r.general));
  }

  Future<void> _confirmDelete(KItem it) async {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchen;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteTitle(it.name)),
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
    if (ok == true) await _run(() => svc.deleteItem(it.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final svc = AppScope.of(context).kitchen;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FilledButton(onPressed: () => _edit(null), child: Text(l.addItemBtn)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: _items.length,
                separatorBuilder: (context, i) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final it = _items[i];
                  final sub = it.sameUnit
                      ? '${it.useUnit} · ${groupName(l, it.group)}'
                      : '${l.itemConversion(it.buyUnit, it.useUnit, fmtMilli(it.factorMilli))} · '
                          '${groupName(l, it.group)}';
                  final subText = it.general ? '$sub · ${l.itemShared}' : sub;
                  return InkWell(
                    onTap: () => _edit(it),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(it.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: it.active ? AppColors.navy : AppColors.muted,
                                  )),
                              Text(subText, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: l.delete,
                          icon: const Icon(Icons.delete_outline, color: AppColors.bad),
                          onPressed: () => _confirmDelete(it),
                        ),
                        Switch(
                          value: it.active,
                          onChanged: (v) => _run(() => svc.setItemActive(it.id, v)),
                        ),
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

class _ItemForm {
  final String name, kind, buy, use;
  final int factor;
  final bool general;
  const _ItemForm(this.name, this.kind, this.buy, this.use, this.factor, this.general);
}

class _ItemDialog extends StatefulWidget {
  final KItem? item;
  const _ItemDialog({this.item});

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _buy = TextEditingController(text: widget.item?.buyUnit ?? '');
  late final _use = TextEditingController(text: widget.item?.useUnit ?? '');
  late final _factor = TextEditingController(
      text: widget.item == null || widget.item!.sameUnit ? '' : editMilli(widget.item!.factorMilli));
  late String _kind = widget.item?.group ?? 'wet';
  late bool _general = widget.item?.general ?? false;

  @override
  void dispose() {
    _name.dispose();
    _buy.dispose();
    _use.dispose();
    _factor.dispose();
    super.dispose();
  }

  bool get _same =>
      _buy.text.trim().isNotEmpty && _buy.text.trim().toLowerCase() == _use.text.trim().toLowerCase();

  Widget _unitField(TextEditingController c, String label) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: c,
            decoration: InputDecoration(labelText: label),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 0, children: [
            for (final u in _quickUnits)
              ActionChip(
                label: Text(u, style: const TextStyle(fontSize: 13, color: AppColors.navy, fontWeight: FontWeight.w600)),
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => c.text = u),
              ),
          ]),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final buy = _buy.text.trim();
    final use = _use.text.trim();
    return AlertDialog(
      title: Text(widget.item == null ? l.itemNew : l.itemEdit),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _name,
                autofocus: widget.item == null,
                decoration: InputDecoration(labelText: l.itemName),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                for (final g in kItemGroups)
                  PillChip(label: groupName(l, g), selected: _kind == g, onTap: () => setState(() => _kind = g)),
              ]),
              const SizedBox(height: 12),
              _unitField(_buy, l.itemBuyUnit),
              const SizedBox(height: 12),
              _unitField(_use, l.itemUseUnit),
              if (buy.isNotEmpty && use.isNotEmpty && !_same) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _factor,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: l.itemFactor(buy, use)),
                  onChanged: (_) => setState(() {}),
                ),
              ],
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.itemShared),
                subtitle: Text(l.itemSharedHint),
                value: _general,
                onChanged: (v) => setState(() => _general = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () {
            final f = _same ? 1000 : (parseMilli(_factor.text) ?? 0);
            Navigator.pop(context, _ItemForm(_name.text, _kind, _buy.text, _use.text, f, _general));
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}