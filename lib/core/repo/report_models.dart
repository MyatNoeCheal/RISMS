import '../ledger/ledger.dart';

enum ReportType {
  daily,
  purchases,
  sales,
  transfers,
  stock,
  profit,
  monthly,
  // Kitchen module
  kSales,
  kPurchases,
  kBalance,
  // Staff module
  sPayroll,
  sFood;

  static const barTypes = [daily, purchases, sales, transfers, stock, profit, monthly];
  static const kitchenTypes = [kSales, kBalance];
  static const whTypes = [kPurchases];
  static const bbqTypes = [kSales, kBalance];
  static const staffTypes = [sPayroll, sFood];
}

/// Column meaning. The screen turns these into words in the current language.
enum ReportCol {
  date,
  supplier,
  product,
  qty,
  unitCost,
  lineTotal,
  sales,
  units,
  purchases,
  countDiff,
  revenue,
  cost,
  profit,
  margin,
  location,
  kind,
  note,
  direction,
  wh,
  saleStock,
  stockTotal,
  stockValue,
  month,
  dish,
  item,
  received,
  used,
  remaining,
  employee,
  base,
  bonus,
  deduction,
  net,
  source,
  whFood,
  extFood,
  total;

  static const _text = {
    date,
    supplier,
    product,
    location,
    kind,
    note,
    direction,
    month,
    dish,
    item,
    employee,
    source,
  };

  /// Numbers are right-aligned, text is left-aligned.
  bool get numeric => !_text.contains(this);
}

/// A cell whose words depend on the language, e.g. Code('adj', 'damaged').
class Code {
  final String group; // 'loc' | 'adj' | 'dir'  (loc: wh | sale | kitchen | bbq)
  final String value;
  const Code(this.group, this.value);
}

class DayValue {
  final String day; // YYYY-MM-DD
  final int value;
  const DayValue(this.day, this.value);
}

/// First and last day (inclusive) of a report, as 'YYYY-MM-DD'.
class DateRange {
  final String from;
  final String to;
  const DateRange(this.from, this.to);

  factory DateRange.thisMonth(DateTime now) =>
      DateRange(ymd(DateTime(now.year, now.month, 1)), ymd(now));

  factory DateRange.lastMonth(DateTime now) => DateRange(
      ymd(DateTime(now.year, now.month - 1, 1)), ymd(DateTime(now.year, now.month, 0)));

  /// Every day from [from] to [to].
  List<String> days() {
    final out = <String>[];
    var d = DateTime.parse(from);
    final end = DateTime.parse(to);
    var cur = DateTime.utc(d.year, d.month, d.day);
    final last = DateTime.utc(end.year, end.month, end.day);
    while (!cur.isAfter(last)) {
      out.add(ymd(cur));
      cur = cur.add(const Duration(days: 1));
    }
    return out;
  }
}

class ReportResult {
  final ReportType type;
  final DateRange range;
  final List<ReportCol> columns;

  /// Cells are int, double (a percentage), String, Code or null.
  final List<List<Object?>> rows;

  /// Summary numbers shown as cards: int, or double for a percentage.
  final List<MapEntry<ReportCol, num>> totals;

  /// Sales per day, for the bar chart (only some reports have it).
  final List<DayValue> series;

  const ReportResult({
    required this.type,
    required this.range,
    required this.columns,
    required this.rows,
    this.totals = const [],
    this.series = const [],
  });
}