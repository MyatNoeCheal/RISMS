import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/ledger/ledger.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import 'loc_names.dart';

/// Home of a department (Kitchen, BBQ, Juice or Pounded): sales, the Kitchen's own stock, recent sales. Buying and transfers happen in
/// the Main WH, so they are not on this page.
class KitchenHomePage extends StatefulWidget {
  final ValueChanged<int> onGo; // 2 = Sale
  final KLoc section;
  const KitchenHomePage({super.key, required this.onGo, this.section = KLoc.kitchen});

  @override
  State<KitchenHomePage> createState() => _KitchenHomePageState();
}

class _KitchenHomePageState extends State<KitchenHomePage> {
  int? _value, _count, _salesToday, _salesMonth;
  List<KSaleRecord> _recent = const [];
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
    final now = DateTime.now();
    final from = ymd(DateTime(now.year, now.month, 1));
    final to = ymd(DateTime(now.year, now.month + 1, 0));
    final today = ymd(now);
    final stock = await app.kitchenRepo.stockRows();
    final salesToday = await app.kitchenSalesRepo.salesTotal(today, today, section: widget.section);
    final salesMonth = await app.kitchenSalesRepo.salesTotal(from, to, section: widget.section);
    final recent = await app.kitchenSalesRepo.sales(limit: 6, section: widget.section);
    if (!mounted) return;
    setState(() {
      _value = stock.fold<int>(0, (s, r) => s + r.valueOf(r.milliAt(widget.section)));
      _count = stock.where((r) => r.milliAt(widget.section) > 0).length;
      _salesToday = salesToday;
      _salesMonth = salesMonth;
      _recent = recent;
    });
  }

  Widget _stat(String label, String value) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ready = _value != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${locName(l, widget.section)} · ${l.navHome}', style: Theme.of(context).textTheme.headlineMedium),
        Text(ymd(DateTime.now()), style: const TextStyle(color: AppColors.muted, fontSize: 15)),
        const SizedBox(height: 12),
        ChipBar(children: [
          FilledButton.icon(
            onPressed: () => widget.onGo(2),
            icon: const Icon(Icons.shopping_bag_outlined),
            label: Text(l.saleTabNew),
          ),
        ]),
        const SizedBox(height: 14),
        Expanded(
          child: !ready
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _stat(l.homeTodaySales, '${ks(_salesToday!)} Ks'),
                    const SizedBox(height: 10),
                    _stat(l.homeThisMonth, '${ks(_salesMonth!)} Ks'),
                    const SizedBox(height: 10),
                    _stat(l.stockValue, '${ks(_value!)} Ks'),
                    const SizedBox(height: 10),
                    _stat(l.itemsInStock, '$_count'),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l.homeRecentSales, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 6),
                          if (_recent.isEmpty)
                            Text(l.noRecords, style: const TextStyle(color: AppColors.muted)),
                          for (final r in _recent)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(children: [
                                Expanded(
                                  child: Text(
                                      '#${r.id} · ${r.date.substring(5, 16)}'
                                      '${r.takeAway ? ' · ${l.orderTakeAway}' : ''}',
                                      style: TextStyle(
                                          color: r.voided ? AppColors.muted : AppColors.navy,
                                          decoration: r.voided ? TextDecoration.lineThrough : null)),
                                ),
                                Text('${ks(r.total)} Ks',
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                              ]),
                            ),
                        ]),
                      ),
                    ),
                  ]),
                ),
        ),
      ]),
    );
  }
}