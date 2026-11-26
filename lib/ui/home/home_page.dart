import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/ledger/ledger.dart';
import '../../core/repo/catalog_repo.dart';
import '../../core/repo/history_repo.dart';
import '../../core/reports/report_models.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets.dart';
import '../wh/wh_stock_view.dart' show lowStockLimit;

/// Home dashboard: today's numbers, what is running low, recent sales, shortcuts.
class HomePage extends StatefulWidget {
  /// Switches the main navigation: 1 = WH, 2 = Sale, 3 = Reports.
  final ValueChanged<int> onGo;
  const HomePage({super.key, required this.onGo});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _Data {
  final int todaySales, todayProfit, todayCount, yesterdaySales, monthSales;
  final List<(ProductInfo, int)> low; // product and its WH stock, lowest first
  final List<HistoryRecord> recent;
  final String? lastSaleCount;
  const _Data(this.todaySales, this.todayProfit, this.todayCount, this.yesterdaySales,
      this.monthSales, this.low, this.recent, this.lastSaleCount);
}

class _HomePageState extends State<HomePage> {
  _Data? _data;
  bool _started = false;
  final String _today = ymd(DateTime.now());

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
    final today = await app.reports.run(ReportType.sales, DateRange(_today, _today));
    final yesterdayDay = ymd(DateTime(now.year, now.month, now.day - 1));
    final yesterday = await app.reports.run(ReportType.sales, DateRange(yesterdayDay, yesterdayDay));
    final month = await app.reports.run(ReportType.sales, DateRange.thisMonth(now));
    final products = await app.catalog.products();
    final wh = await Ledger.stockMap(app.db, Loc.wh);
    final low = [
      for (final p in products)
        if ((wh[p.id] ?? 0) <= lowStockLimit) (p, wh[p.id] ?? 0),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final recent = (await app.history.sales(limit: 6));
    final count = await app.history.salesCountOn(_today);
    final lastCount = await app.catalog.lastCountDay(Loc.sale);
    if (!mounted) return;
    setState(() => _data = _Data(
          today.totals[0].value.toInt(),
          today.totals[1].value.toInt(),
          count,
          yesterday.totals[0].value.toInt(),
          month.totals[0].value.toInt(),
          low,
          recent,
          lastCount,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = _data;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.navHome, style: Theme.of(context).textTheme.headlineMedium),
          Text(_today, style: const TextStyle(color: AppColors.muted, fontSize: 15)),
          const SizedBox(height: 12),
          ChipBar(children: [
            FilledButton.icon(
              onPressed: () => widget.onGo(2),
              icon: const Icon(Icons.shopping_bag_outlined),
              label: Text(l.saleTabNew),
            ),
            OutlinedButton.icon(
              onPressed: () => widget.onGo(1),
              icon: const Icon(Icons.warehouse_outlined),
              label: Text(l.newPurchase),
            ),
            OutlinedButton.icon(
              onPressed: () => widget.onGo(3),
              icon: const Icon(Icons.bar_chart_outlined),
              label: Text(l.navReports),
            ),
          ]),
          const SizedBox(height: 14),
          Expanded(
            child: d == null
                ? const Center(child: CircularProgressIndicator())
                : _Body(data: d, today: _today, onGo: widget.onGo),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final _Data data;
  final String today;
  final ValueChanged<int> onGo;
  const _Body({required this.data, required this.today, required this.onGo});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = data;
    final counted = d.lastSaleCount != null && d.lastSaleCount!.compareTo(today) >= 0;

    final cards = [
      _StatCard(
          label: l.homeTodaySales,
          value: ks(d.todaySales),
          note: '${l.homeSalesCount(d.todayCount)} · ${l.homeYesterday(ks(d.yesterdaySales))}'),
      _StatCard(
          label: l.homeTodayProfit,
          value: ks(d.todayProfit),
          color: d.todayProfit < 0 ? AppColors.bad : AppColors.navy),
      _StatCard(label: l.homeThisMonth, value: ks(d.monthSales)),
    ];

    final lowCard = _Panel(
      title: l.homeLowTitle,
      action: l.navWh,
      onAction: () => onGo(1),
      child: d.low.isEmpty
          ? Text(l.homeNothingLow, style: const TextStyle(color: AppColors.muted))
          : Column(children: [
              for (final (p, n) in d.low.take(8))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Expanded(
                        child: Text(p.label,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                          color: n == 0 ? AppColors.badBg : AppColors.warnBg,
                          borderRadius: BorderRadius.circular(20)),
                      child: Text(n == 0 ? l.statusEmpty : '${l.statusLow} · $n',
                          style: TextStyle(
                              color: n == 0 ? AppColors.bad : AppColors.warn,
                              fontWeight: FontWeight.w800,
                              fontSize: 12)),
                    ),
                  ]),
                ),
            ]),
    );

    final recentCard = _Panel(
      title: l.homeRecentSales,
      action: l.navSale,
      onAction: () => onGo(2),
      child: d.recent.isEmpty
          ? Text(l.noRecords, style: const TextStyle(color: AppColors.muted))
          : Column(children: [
              for (final r in d.recent)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    Expanded(
                      child: Text('#${r.id} · ${r.date.substring(5, 16)}',
                          style: TextStyle(
                              color: r.voided ? AppColors.muted : AppColors.navy,
                              decoration: r.voided ? TextDecoration.lineThrough : null)),
                    ),
                    Text('${ks(r.total)} Ks',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ]),
                ),
            ]),
    );

    final countBanner = Card(
      color: counted ? AppColors.okBg : AppColors.warnBg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(counted ? Icons.check_circle_outline : Icons.pending_outlined,
              color: counted ? AppColors.ok : AppColors.warn),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              counted ? l.homeCountDone : l.homeCountPending,
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: counted ? AppColors.ok : AppColors.warn),
            ),
          ),
          if (!counted) TextButton(onPressed: () => onGo(2), child: Text(l.saleTabCount)),
        ]),
      ),
    );

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 800;
      return SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 14),
                    Expanded(child: cards[i]),
                  ],
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final card in cards) ...[card, const SizedBox(height: 10)],
                ]),
          const SizedBox(height: 4),
          countBanner,
          const SizedBox(height: 10),
          wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: lowCard),
                  const SizedBox(width: 14),
                  Expanded(child: recentCard),
                ])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [lowCard, const SizedBox(height: 10), recentCard]),
        ]),
      );
    });
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? note;
  final Color color;
  const _StatCard({required this.label, required this.value, this.note, this.color = AppColors.navy});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: color)),
            ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(note!, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onAction;
  final Widget child;
  const _Panel({required this.title, required this.action, required this.onAction, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
              TextButton(onPressed: onAction, child: Text(action)),
            ]),
            child,
          ],
        ),
      ),
    );
  }
}