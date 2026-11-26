import 'package:sqflite_common/sqlite_api.dart';

import 'report_models.dart';
import 'report_sql.dart';

/// Read-only reports. Money is whole Ks; margin is a percentage with one decimal.
class ReportService {
  final Database db;
  const ReportService(this.db);

  Future<ReportResult> run(ReportType type, DateRange range) {
    switch (type) {
      case ReportType.daily:
        return _daily(range);
      case ReportType.purchases:
        return _purchases(range);
      case ReportType.sales:
        return _sales(range);
      case ReportType.transfers:
        return _transfers(range);
      case ReportType.stock:
        return _stock(range);
      case ReportType.profit:
        return _profit(range);
      case ReportType.monthly:
        return _monthly(range);
      case ReportType.kSales:
      case ReportType.kPurchases:
      case ReportType.kBalance:
      case ReportType.sPayroll:
      case ReportType.sFood:
        throw UnsupportedError('Kitchen reports are run by KitchenReportService');
    }
  }

  // ------------------------------------------------------------------ helpers

  static String _label(Object? name, Object? size) => size == null ? '$name' : '$name $size';

  static int _int(Object? v) => (v as int?) ?? 0;

  /// Profit as a percentage of sales, one decimal; 0 when there were no sales.
  static double margin(int revenue, int cost) =>
      revenue == 0 ? 0.0 : ((revenue - cost) * 1000 / revenue).round() / 10;

  Future<List<Map<String, Object?>>> _q(String sql, DateRange r) => db.rawQuery(sql, [r.from, r.to]);

  // -------------------------------------------------------------------- sales

  /// Cards (sales, profit, margin), sales-per-day chart, and the best-selling products.
  Future<ReportResult> _sales(DateRange r) async {
    final rows = await _q(ReportSql.salesByProduct, r);
    var rev = 0;
    var cost = 0;
    for (final x in rows) {
      rev += _int(x['rev']);
      cost += _int(x['cost']);
    }
    final perDay = {for (final x in await _q(ReportSql.salesByDay, r)) x['d'] as String: _int(x['rev'])};

    return ReportResult(
      type: ReportType.sales,
      range: r,
      columns: const [
        ReportCol.product,
        ReportCol.qty,
        ReportCol.revenue,
        ReportCol.profit,
        ReportCol.margin,
      ],
      rows: [
        for (final x in rows.take(10))
          [
            _label(x['name'], x['size']),
            _int(x['qty']),
            _int(x['rev']),
            _int(x['rev']) - _int(x['cost']),
            margin(_int(x['rev']), _int(x['cost'])),
          ],
      ],
      totals: [
        MapEntry(ReportCol.sales, rev),
        MapEntry(ReportCol.profit, rev - cost),
        MapEntry(ReportCol.margin, margin(rev, cost)),
      ],
      series: [for (final d in r.days()) DayValue(d, perDay[d] ?? 0)],
    );
  }

  /// Every product with its quantity, revenue, cost and profit.
  Future<ReportResult> _profit(DateRange r) async {
    final rows = [...await _q(ReportSql.salesByProduct, r)]; // copy: query results are read-only
    var rev = 0;
    var cost = 0;
    for (final x in rows) {
      rev += _int(x['rev']);
      cost += _int(x['cost']);
    }
    rows.sort((a, b) => (_int(b['rev']) - _int(b['cost'])).compareTo(_int(a['rev']) - _int(a['cost'])));
    return ReportResult(
      type: ReportType.profit,
      range: r,
      columns: const [
        ReportCol.product,
        ReportCol.qty,
        ReportCol.revenue,
        ReportCol.cost,
        ReportCol.profit,
        ReportCol.margin,
      ],
      rows: [
        for (final x in rows)
          [
            _label(x['name'], x['size']),
            _int(x['qty']),
            _int(x['rev']),
            _int(x['cost']),
            _int(x['rev']) - _int(x['cost']),
            margin(_int(x['rev']), _int(x['cost'])),
          ],
      ],
      totals: [
        MapEntry(ReportCol.sales, rev),
        MapEntry(ReportCol.profit, rev - cost),
        MapEntry(ReportCol.margin, margin(rev, cost)),
      ],
    );
  }

  // -------------------------------------------------------------------- daily

  Future<ReportResult> _daily(DateRange r) async {
    final sales = {for (final x in await _q(ReportSql.salesByDay, r)) x['d'] as String: x};
    final purchases = {
      for (final x in await _q(ReportSql.purchasesByDay, r)) x['d'] as String: _int(x['amount'])
    };
    final counts = {
      for (final x in await _q(ReportSql.countDiffByDay, r)) x['d'] as String: _int(x['diff'])
    };

    final rows = <List<Object?>>[];
    var salesTotal = 0;
    var purchaseTotal = 0;
    final series = <DayValue>[];
    for (final d in r.days()) {
      final s = _int(sales[d]?['rev']);
      series.add(DayValue(d, s));
      if (!sales.containsKey(d) && !purchases.containsKey(d) && !counts.containsKey(d)) continue;
      final p = purchases[d] ?? 0;
      salesTotal += s;
      purchaseTotal += p;
      rows.add([d, s, _int(sales[d]?['units']), p, counts[d] ?? 0]);
    }
    return ReportResult(
      type: ReportType.daily,
      range: r,
      columns: const [
        ReportCol.date,
        ReportCol.sales,
        ReportCol.units,
        ReportCol.purchases,
        ReportCol.countDiff,
      ],
      rows: rows,
      totals: [
        MapEntry(ReportCol.sales, salesTotal),
        MapEntry(ReportCol.purchases, purchaseTotal),
      ],
      series: series,
    );
  }

  // ---------------------------------------------------------------- purchases

  Future<ReportResult> _purchases(DateRange r) async {
    final rows = await _q(ReportSql.purchaseLines, r);
    var total = 0;
    var units = 0;
    for (final x in rows) {
      total += _int(x['qty']) * _int(x['cost']);
      units += _int(x['qty']);
    }
    return ReportResult(
      type: ReportType.purchases,
      range: r,
      columns: const [
        ReportCol.date,
        ReportCol.supplier,
        ReportCol.product,
        ReportCol.qty,
        ReportCol.unitCost,
        ReportCol.lineTotal,
      ],
      rows: [
        for (final x in rows)
          [
            x['d'],
            x['supplier'],
            _label(x['name'], x['size']),
            _int(x['qty']),
            _int(x['cost']),
            _int(x['qty']) * _int(x['cost']),
          ],
      ],
      totals: [MapEntry(ReportCol.lineTotal, total), MapEntry(ReportCol.qty, units)],
    );
  }

  // --------------------------------------------------------------- transfers

  Future<ReportResult> _transfers(DateRange r) async {
    final rows = await _q(ReportSql.transfers, r);
    var units = 0;
    for (final x in rows) {
      units += _int(x['qty']);
    }
    return ReportResult(
      type: ReportType.transfers,
      range: r,
      columns: const [ReportCol.date, ReportCol.product, ReportCol.qty, ReportCol.note],
      rows: [
        for (final x in rows) [x['d'], _label(x['name'], x['size']), _int(x['qty']), x['note'] ?? ''],
      ],
      totals: [MapEntry(ReportCol.qty, units)],
    );
  }

  // ------------------------------------------------------------------- stock

  /// Stock right now (the date range does not apply), valued at the latest purchase cost.
  Future<ReportResult> _stock(DateRange r) async {
    final rows = await db.rawQuery(ReportSql.stockNow);
    final out = <List<Object?>>[];
    var units = 0;
    var value = 0;
    for (final x in rows) {
      final wh = _int(x['wh']);
      final sale = _int(x['sale']);
      if (x['active'] != 1 && wh == 0 && sale == 0) continue;
      final total = wh + sale;
      final v = total * _int(x['cost']);
      units += total;
      value += v;
      out.add([_label(x['name'], x['size']), wh, sale, total, v]);
    }
    return ReportResult(
      type: ReportType.stock,
      range: r,
      columns: const [
        ReportCol.product,
        ReportCol.wh,
        ReportCol.saleStock,
        ReportCol.stockTotal,
        ReportCol.stockValue,
      ],
      rows: out,
      totals: [MapEntry(ReportCol.stockTotal, units), MapEntry(ReportCol.stockValue, value)],
    );
  }

  // ----------------------------------------------------------------- monthly

  Future<ReportResult> _monthly(DateRange r) async {
    final sales = {for (final x in await _q(ReportSql.salesByMonth, r)) x['m'] as String: x};
    final purchases = {
      for (final x in await _q(ReportSql.purchasesByMonth, r)) x['m'] as String: _int(x['amount'])
    };
    final months = {...sales.keys, ...purchases.keys}.toList()..sort();
    final rows = <List<Object?>>[];
    var rev = 0;
    var cost = 0;
    for (final m in months) {
      final s = _int(sales[m]?['rev']);
      final c = _int(sales[m]?['cost']);
      rev += s;
      cost += c;
      rows.add([m, s, c, s - c, purchases[m] ?? 0]);
    }
    return ReportResult(
      type: ReportType.monthly,
      range: r,
      columns: const [
        ReportCol.month,
        ReportCol.sales,
        ReportCol.cost,
        ReportCol.profit,
        ReportCol.purchases,
      ],
      rows: rows,
      totals: [
        MapEntry(ReportCol.sales, rev),
        MapEntry(ReportCol.profit, rev - cost),
        MapEntry(ReportCol.margin, margin(rev, cost)),
      ],
    );
  }
}