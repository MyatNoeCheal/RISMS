import 'package:sqflite_common/sqlite_api.dart';

import '../reports/report_models.dart';
import 'qty.dart';

/// Read-only staff reports in the same shape as the other reports. Money is whole Ks.
class StaffReportService {
  final Database db;
  const StaffReportService(this.db);

  Future<ReportResult> run(ReportType type, DateRange range) {
    switch (type) {
      case ReportType.sPayroll:
        return _payroll(range);
      case ReportType.sFood:
        return _food(range);
      default:
        throw UnsupportedError('Not a staff report: $type');
    }
  }

  static int _int(Object? v) => (v as int?) ?? 0;

  /// Salary payments made in the period (by the day they were paid).
  Future<ReportResult> _payroll(DateRange r) async {
    final rows = await db.rawQuery(
        'SELECT s.salary_month AS m, e.emp_name AS name, s.base_amount AS b, s.bonus AS bo, '
        's.deduction AS d, s.net_amount AS n FROM k_salaries s '
        'JOIN k_employees e ON e.employee_id = s.employee_id '
        "WHERE s.status = 'completed' AND s.paid_date BETWEEN ? AND ? "
        'ORDER BY s.paid_date, e.emp_name COLLATE NOCASE',
        [r.from, r.to]);
    var net = 0;
    var bonus = 0;
    var ded = 0;
    final out = <List<Object?>>[];
    for (final x in rows) {
      net += _int(x['n']);
      bonus += _int(x['bo']);
      ded += _int(x['d']);
      out.add([x['m'], x['name'], _int(x['b']), _int(x['bo']), _int(x['d']), _int(x['n'])]);
    }
    return ReportResult(
      type: ReportType.sPayroll,
      range: r,
      columns: const [
        ReportCol.month,
        ReportCol.employee,
        ReportCol.base,
        ReportCol.bonus,
        ReportCol.deduction,
        ReportCol.net,
      ],
      rows: out,
      totals: [
        MapEntry(ReportCol.net, net),
        MapEntry(ReportCol.bonus, bonus),
        MapEntry(ReportCol.deduction, ded),
      ],
    );
  }

  /// Staff meals in the period: taken from the WH vs bought outside.
  Future<ReportResult> _food(DateRange r) async {
    final heads = await db.rawQuery(
        'SELECT food_id AS id, food_date AS d, source AS s, amount AS a, note FROM k_staff_food '
        "WHERE status = 'completed' AND substr(food_date, 1, 10) BETWEEN ? AND ? "
        'ORDER BY food_date, food_id',
        [r.from, r.to]);
    final items = <int, List<String>>{};
    if (heads.isNotEmpty) {
      final ids = heads.map((h) => h['id'] as int).join(',');
      for (final x in await db.rawQuery(
          'SELECT fi.food_id AS id, i.item_name AS name, i.use_unit AS unit, fi.qty_milli AS q '
          'FROM k_staff_food_items fi JOIN k_items i ON i.item_id = fi.item_id '
          'WHERE fi.food_id IN ($ids) ORDER BY fi.food_item_id')) {
        (items[x['id'] as int] ??= []).add('${x['name']} ${fmtMilli(_int(x['q']))} ${x['unit']}');
      }
    }
    var wh = 0;
    var ext = 0;
    final out = <List<Object?>>[];
    for (final h in heads) {
      final fromWh = h['s'] == 'wh';
      final a = _int(h['a']);
      if (fromWh) {
        wh += a;
      } else {
        ext += a;
      }
      final what = fromWh
          ? [...?items[h['id'] as int], if ((h['note'] as String?)?.isNotEmpty ?? false) h['note'] as String]
              .join(', ')
          : (h['note'] as String? ?? '');
      out.add([(h['d'] as String).substring(0, 10), Code('src', fromWh ? 'wh' : 'external'), what, a]);
    }
    return ReportResult(
      type: ReportType.sFood,
      range: r,
      columns: const [ReportCol.date, ReportCol.source, ReportCol.note, ReportCol.total],
      rows: out,
      totals: [
        MapEntry(ReportCol.whFood, wh),
        MapEntry(ReportCol.extFood, ext),
        MapEntry(ReportCol.total, wh + ext),
      ],
    );
  }
}