import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/kitchen/qty.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'loc_names.dart';

/// Kitchen main WH stock: every item with its quantity (in the use unit) and value.
class KitchenStockView extends StatefulWidget {
  const KitchenStockView({super.key});

  @override
  State<KitchenStockView> createState() => _KitchenStockViewState();
}

class _KitchenStockViewState extends State<KitchenStockView> {
  List<KStockRow>? _rows;
  String _filter = 'all'; // all | wet | dry | shared
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      AppScope.of(context).kitchenRepo.stockRows().then((r) {
        if (mounted) setState(() => _rows = r);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final all = _rows;
    if (all == null) return const Center(child: CircularProgressIndicator());
    final rows = [
      for (final r in all)
        if (_filter == 'all' ||
            (_filter == 'shared' ? r.item.general : r.item.group == _filter))
          r,
    ];
    final value = rows.fold<int>(0, (s, r) => s + r.value);
    final inStock = rows.where((r) => r.whMilli > 0).length;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ChipBar(children: [
        PillChip(label: l.allCategories, selected: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
        for (final g in kItemGroups)
          PillChip(label: groupName(l, g), selected: _filter == g, onTap: () => setState(() => _filter = g)),
        PillChip(label: l.itemShared, selected: _filter == 'shared', onTap: () => setState(() => _filter = 'shared')),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.stockValue.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('${ks(value)} Ks',
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.itemsInStock.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
                Text('$inStock',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      ]),
      Expanded(
        child: rows.isEmpty
            ? Center(
                child: Text(l.kitchenItemsEmpty,
                    textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)))
            : Card(
                child: ListView.separated(
                  padding: const EdgeInsets.all(8),
                  itemCount: rows.length,
                  separatorBuilder: (context, i) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    final empty = r.whMilli <= 0;
                    return ListTile(
                      title: Text(r.item.name,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: r.item.active ? AppColors.navy : AppColors.muted)),
                      subtitle: Text([
                        groupName(l, r.item.group),
                        if (r.item.general) l.itemShared,
                        for (final loc in kTransferTargets)
                          if (r.milliAt(loc) != 0) '${locName(l, loc)} ${fmtMilli(r.milliAt(loc))}',
                      ].join(' · ')),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${fmtMilli(r.whMilli)} ${r.item.useUnit}',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: empty ? AppColors.bad : AppColors.navy)),
                          Text('${ks(r.value)} Ks',
                              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    ]);
  }
}