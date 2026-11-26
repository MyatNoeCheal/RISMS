import 'package:sqflite_common/sqlite_api.dart';

import '../reports/report_models.dart';
import 'kitchen_models.dart';
import '../reports/report_service.dart';
import 'qty.dart';

/// Read-only kitchen reports, in the same shape as the bar reports so the same screen, table,
/// CSV and PDF export work for both. Money is whole Ks.
class KitchenReportService {
  final Database db;
  const KitchenReportService(this.db);

  /// [section] limits sales and section stock to Kitchen or BBQ (null = both).
  Future<ReportResult> run(ReportType type, DateRange range, {KLoc? section}) {
    switch (type) {
      case ReportType.kSales:
        return _sales(range, section);
      case ReportType.kPurchases:
        return _purchases(range);
      case ReportType.kBalance:
        return _balance(range, section);
      default:
        throw UnsupportedError('Not a kitchen report: $type');
    }
  }

  static int _int(Object? v) => (v as int?) ?? 0;

  // Price per buying unit of the latest completed purchase of the item `i`.
  static const _latestPrice = '''
    COALESCE((SELECT pi.unit_price FROM k_purchase_items pi
              JOIN k_purchases pu ON pu.purchase_id = pi.purchase_id
              WHERE pi.item_id = i.item_id AND pu.status = 'completed'
              ORDER BY pu.purchase_date DESC, pi.purchase_item_id DESC LIMIT 1), 0)''';

  // -------------------------------------------------------------------- sales

  /// Sales by dish. Cost is the recipe's ingredients at their latest buying price.
  Future<ReportResult> _sales(DateRange r, KLoc? section) async {
    final secSql = section == null ? '' : "AND si.section = '${section.db}'";
    final sold = await db.rawQuery(
        'SELECT si.menu_id AS mid, m.menu_name AS name, si.section AS sec, '
        'SUM(si.qty) AS q, SUM(si.qty * (si.unit_price + si.packing_price)) AS rev '
        'FROM k_sale_items si JOIN k_sales s ON s.sale_id = si.sale_id '
        'JOIN k_menu m ON m.menu_id = si.menu_id '
        "WHERE s.status = 'completed' AND substr(s.sale_date, 1, 10) BETWEEN ? AND ? $secSql "
        'GROUP BY si.menu_id, si.section ORDER BY rev DESC, name COLLATE NOCASE',
        [r.from, r.to]);

    final recipe = await db.rawQuery('''
      SELECT rc.menu_id AS mid, rc.qty_milli AS q, i.factor_milli AS f, $_latestPrice AS price
      FROM k_recipe rc JOIN k_items i ON i.item_id = rc.item_id''');
    final perServing = <int, int>{};
    for (final x in recipe) {
      final f = x['f'] as int;
      final c = (_int(x['q']) * _int(x['price']) + f ~/ 2) ~/ f;
      perServing[x['mid'] as int] = (perServing[x['mid'] as int] ?? 0) + c;
    }

    var rev = 0;
    var cost = 0;
    final rows = <List<Object?>>[];
    for (final x in sold) {
      final q = _int(x['q']);
      final rv = _int(x['rev']);
      final cs = (perServing[x['mid'] as int] ?? 0) * q;
      rev += rv;
      cost += cs;
      rows.add([x['name'], Code('loc', x['sec'] as String), q, rv, cs, rv - cs, ReportService.margin(rv, cs)]);
    }

    final perDay = {
      for (final x in await db.rawQuery(
          'SELECT substr(s.sale_date, 1, 10) AS d, SUM(si.qty * (si.unit_price + si.packing_price)) AS rev '
          'FROM k_sale_items si JOIN k_sales s ON s.sale_id = si.sale_id '
          "WHERE s.status = 'completed' AND substr(s.sale_date, 1, 10) BETWEEN ? AND ? $secSql GROUP BY d",
          [r.from, r.to]))
        x['d'] as String: _int(x['rev'])
    };

    return ReportResult(
      type: ReportType.kSales,
      range: r,
      columns: const [
        ReportCol.dish,
        ReportCol.location,
        ReportCol.qty,
        ReportCol.revenue,
        ReportCol.cost,
        ReportCol.profit,
        ReportCol.margin,
      ],
      rows: rows,
      totals: [
        MapEntry(ReportCol.sales, rev),
        MapEntry(ReportCol.profit, rev - cost),
        MapEntry(ReportCol.margin, ReportService.margin(rev, cost)),
      ],
      series: [for (final d in r.days()) DayValue(d, perDay[d] ?? 0)],
    );
  }

  // ---------------------------------------------------------------- purchases

  Future<ReportResult> _purchases(DateRange r) async {
    final rows = await db.rawQuery(
        'SELECT pu.purchase_date AS d, s.supplier_name AS sup, i.item_name AS name, '
        'i.buy_unit AS unit, pi.buy_qty_milli AS q, pi.unit_price AS p '
        'FROM k_purchase_items pi JOIN k_purchases pu ON pu.purchase_id = pi.purchase_id '
        'JOIN k_items i ON i.item_id = pi.item_id '
        'LEFT JOIN suppliers s ON s.supplier_id = pu.supplier_id '
        "WHERE pu.status = 'completed' AND substr(pu.purchase_date, 1, 10) BETWEEN ? AND ? "
        'ORDER BY pu.purchase_date, pi.purchase_item_id',
        [r.from, r.to]);
    var total = 0;
    final out = <List<Object?>>[];
    for (final x in rows) {
      final q = _int(x['q']);
      final p = _int(x['p']);
      final line = lineTotal(q, p);
      total += line;
      out.add([
        (x['d'] as String).substring(0, 10),
        x['sup'],
        x['name'],
        '${fmtMilli(q)} ${x['unit']}',
        p,
        line,
      ]);
    }
    return ReportResult(
      type: ReportType.kPurchases,
      range: r,
      columns: const [
        ReportCol.date,
        ReportCol.supplier,
        ReportCol.item,
        ReportCol.qty,
        ReportCol.unitCost,
        ReportCol.lineTotal,
      ],
      rows: out,
      totals: [MapEntry(ReportCol.purchases, total)],
    );
  }

  // ------------------------------------------------------------------ balance

  /// For Kitchen and BBQ: what came in from the WH, what sales used, and what is left at the
  /// end of the period.
  Future<ReportResult> _balance(DateRange r, KLoc? section) async {
    final locSql = section == null ? "IN ('kitchen', 'bbq', 'juice', 'pounded')" : "= '${section.db}'";
    final rows = await db.rawQuery('''
      SELECT i.item_name AS name, i.use_unit AS unit, i.factor_milli AS f, l.location AS loc,
        $_latestPrice AS price,
        SUM(CASE WHEN l.event_type = 'transfer_in' AND l.event_day BETWEEN ? AND ?
                 THEN l.qty_milli ELSE 0 END) AS rec,
        -SUM(CASE WHEN l.event_type = 'sale_use' AND l.event_day BETWEEN ? AND ?
                  THEN l.qty_milli ELSE 0 END) AS used,
        SUM(CASE WHEN l.event_day <= ? THEN l.qty_milli ELSE 0 END) AS rem
      FROM k_ledger l JOIN k_items i ON i.item_id = l.item_id
      WHERE l.voided = 0 AND l.location $locSql
      GROUP BY l.item_id, l.location
      HAVING rec != 0 OR used != 0 OR rem != 0
      ORDER BY l.location, i.item_name COLLATE NOCASE''', [r.from, r.to, r.from, r.to, r.to]);

    var value = 0;
    final out = <List<Object?>>[];
    for (final x in rows) {
      final u = x['unit'];
      final rem = _int(x['rem']);
      final f = x['f'] as int;
      value += (rem * _int(x['price']) + f ~/ 2) ~/ f;
      out.add([
        x['name'],
        Code('loc', x['loc'] as String),
        '${fmtMilli(_int(x['rec']))} $u',
        '${fmtMilli(_int(x['used']))} $u',
        '${fmtMilli(rem)} $u',
      ]);
    }
    return ReportResult(
      type: ReportType.kBalance,
      range: r,
      columns: const [
        ReportCol.item,
        ReportCol.location,
        ReportCol.received,
        ReportCol.used,
        ReportCol.remaining,
      ],
      rows: out,
      totals: [MapEntry(ReportCol.stockValue, value)],
    );
  }
}