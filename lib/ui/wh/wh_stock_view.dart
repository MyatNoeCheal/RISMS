import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/ledger/ledger.dart';
import '../../core/repo/catalog_repo.dart';
import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../theme.dart';

/// A product at or below this many units in WH is shown as "Low".
const int lowStockLimit = 5;

/// WH overview: three summary cards and a table of WH / Sale stock with a status.
class WhStockView extends StatefulWidget {
  const WhStockView({super.key});

  @override
  State<WhStockView> createState() => _WhStockViewState();
}

class _WhStockViewState extends State<WhStockView> {
  List<ProductInfo> _products = const [];
  Map<int, int> _wh = const {};
  Map<int, int> _sale = const {};
  String? _lastCount;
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
    final products = await app.catalog.products();
    final wh = await Ledger.stockMap(app.db, Loc.wh);
    final sale = await Ledger.stockMap(app.db, Loc.sale);
    final last = await app.catalog.lastCountDay(Loc.wh);
    if (!mounted) return;
    setState(() {
      _products = products;
      _wh = wh;
      _sale = sale;
      _lastCount = last;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    var units = 0;
    var lowOrEmpty = 0;
    for (final p in _products) {
      final n = _wh[p.id] ?? 0;
      units += n;
      if (n <= lowStockLimit) lowOrEmpty++;
    }

    final cards = [
      _StatCard(label: l.unitsInWh, value: ks(units)),
      _StatCard(
          label: l.lowOrEmpty,
          value: '$lowOrEmpty',
          color: lowOrEmpty > 0 ? AppColors.warn : AppColors.navy),
      _StatCard(label: l.lastWhCount, value: _lastCount ?? l.never, small: true),
    ];

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 700;
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            wide
                ? Row(children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 14),
                      Expanded(child: cards[i]),
                    ],
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final card in cards) ...[card, const SizedBox(height: 10)],
                  ]),
            const SizedBox(height: 14),
            _StockTable(products: _products, wh: _wh, sale: _sale),
          ],
        ),
      );
    });
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool small;
  const _StatCard(
      {required this.label, required this.value, this.color = AppColors.navy, this.small = false});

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
            Text(value,
                style: TextStyle(
                    fontSize: small ? 28 : 38, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }
}

class _StockTable extends StatelessWidget {
  final List<ProductInfo> products;
  final Map<int, int> wh;
  final Map<int, int> sale;
  const _StockTable({required this.products, required this.wh, required this.sale});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final label = Theme.of(context).textTheme.labelSmall;
    Widget cellR(Widget w, double width) =>
        SizedBox(width: width, child: Align(alignment: Alignment.centerRight, child: w));

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          children: [
            Row(children: [
              Expanded(child: Text(l.colProduct, style: label)),
              cellR(Text(l.locWh.toUpperCase(), style: label), 70),
              cellR(Text(l.locSale.toUpperCase(), style: label), 70),
              cellR(const SizedBox.shrink(), 90),
            ]),
            const Divider(),
            for (final p in products) ...[
              _row(context, p, wh[p.id] ?? 0, sale[p.id] ?? 0, cellR),
              const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, ProductInfo p, int w, int s,
      Widget Function(Widget, double) cellR) {
    final l = AppLocalizations.of(context);
    final (text, fg, bg) = w == 0
        ? (l.statusEmpty, AppColors.bad, AppColors.badBg)
        : w <= lowStockLimit
            ? (l.statusLow, AppColors.warn, AppColors.warnBg)
            : (l.statusOk, AppColors.ok, AppColors.okBg);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(children: [
        Expanded(
          child: Text(p.label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        cellR(
            Text('$w',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: w == 0 ? FontWeight.w800 : FontWeight.w400,
                    color: w == 0 ? AppColors.bad : AppColors.navy)),
            70),
        cellR(Text('$s', style: const TextStyle(fontSize: 16)), 70),
        cellR(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
            child: Text(text,
                style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12)),
          ),
          90,
        ),
      ]),
    );
  }
}