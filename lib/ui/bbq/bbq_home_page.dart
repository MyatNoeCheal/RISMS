import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/kitchen/kitchen_models.dart';
import '../../core/ledger/ledger.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';

/// BBQ home: today's and this month's BBQ sales, BBQ stock value, and items running low.
class BbqHomePage extends StatefulWidget {
  final ValueChanged<int> onGo; // 1 = Stock, 2 = Sale
  const BbqHomePage({super.key, required this.onGo});

  @override
  State<BbqHomePage> createState() => _BbqHomePageState();
}

class _BbqHomePageState extends State<BbqHomePage> {
  int? _today, _month, _value;
  List<KStockRow> _low = const [];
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
    final day = ymd(now);
    final from = ymd(DateTime(now.year, now.month, 1));
    final to = ymd(DateTime(now.year, now.month + 1, 0));
    final sales = app.kitchenSalesRepo;
    final today = await sales.salesTotal(day, day, section: KLoc.bbq);
    final month = await sales.salesTotal(from, to, section: KLoc.bbq);
    final stock = [for (final r in await app.kitchenRepo.stockRows()) if (r.bbqMilli != 0) r];
    if (!mounted) return;
    setState(() {
      _today = today;
      _month = month;
      _value = stock.fold<int>(0, (s, r) => s + r.valueOf(r.bbqMilli));
      _low = [for (final r in stock) if (r.bbqMilli <= 0) r];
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${l.locBbq} · ${l.navHome}', style: Theme.of(context).textTheme.headlineMedium),
        Text(ymd(DateTime.now()), style: const TextStyle(color: AppColors.muted, fontSize: 15)),
        const SizedBox(height: 12),
        ChipBar(children: [
          FilledButton.icon(
              onPressed: () => widget.onGo(2),
              icon: const Icon(Icons.shopping_bag_outlined),
              label: Text(l.saleTabNew)),
          OutlinedButton.icon(
              onPressed: () => widget.onGo(1),
              icon: const Icon(Icons.warehouse_outlined),
              label: Text(l.whTabStock)),
        ]),
        const SizedBox(height: 14),
        Expanded(
          child: _today == null
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _stat(l.homeTodaySales, '${ks(_today!)} Ks'),
                    const SizedBox(height: 10),
                    _stat(l.homeThisMonth, '${ks(_month!)} Ks'),
                    const SizedBox(height: 10),
                    _stat(l.stockValue, '${ks(_value!)} Ks'),
                    if (_low.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Card(
                        color: AppColors.warnBg,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text('${l.statusEmpty}: ${_low.map((r) => r.item.name).join(', ')}',
                              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.warn)),
                        ),
                      ),
                    ],
                  ]),
                ),
        ),
      ]),
    );
  }
}