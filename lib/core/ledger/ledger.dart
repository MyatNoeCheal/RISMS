import 'package:sqflite_common/sqlite_api.dart';

import '../errors.dart';

enum Loc {
  wh,
  sale;

  String get db => name;
  static Loc fromDb(String s) => s == 'wh' ? Loc.wh : Loc.sale;
}

class EventType {
  static const purchase = 'purchase';
  static const sale = 'sale';
  static const transferIn = 'transfer_in';
  static const transferOut = 'transfer_out';
  static const focIn = 'foc_in';
  static const focOut = 'foc_out';
  static const adjustment = 'adjustment';
  static const count = 'count';
  static const countAdjust = 'count_adjust';
}

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String ymdHms(DateTime d) =>
    '${ymd(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:${d.second.toString().padLeft(2, '0')}';

/// Figures for one inventory day and one location (one product).
class DayFigures {
  final int opening;
  final Map<String, int> moves; // event_type -> signed quantity on that day
  const DayFigures(this.opening, this.moves);

  int move(String type) => moves[type] ?? 0;
  int get expected => opening + moves.values.fold(0, (a, b) => a + b);
}

/// Everything that touches the stock_ledger table. All stock maths lives here.
/// Every method takes a [DatabaseExecutor] so it works inside a transaction.
class Ledger {
  /// Event types that are bookkeeping for counts, not real movements.
  static const _notMovement = "('count','count_adjust')";

  // ---------------------------------------------------------------- writing

  static Future<int> add(
    DatabaseExecutor db, {
    required int productId,
    required Loc location,
    required int qtyChange,
    required String eventType,
    required DateTime when,
    int? refId,
    int? groupId,
    String? reason,
    String? note,
    int? ledgerId,
  }) {
    return db.insert('stock_ledger', {
      if (ledgerId != null) 'ledger_id': ledgerId,
      'product_id': productId,
      'location': location.db,
      'qty_change': qtyChange,
      'event_type': eventType,
      'event_date': ymdHms(when),
      'event_day': ymd(when),
      'ref_id': refId,
      'group_id': groupId,
      'reason': reason,
      'note': note,
    });
  }

  // ---------------------------------------------------------------- reading

  /// Current stock of every product in [location]: product_id -> units.
  static Future<Map<int, int>> stockMap(DatabaseExecutor db, Loc location) async {
    final rows = await db.rawQuery(
      '''SELECT p.product_id AS pid, COALESCE(SUM(l.qty_change), 0) AS qty
         FROM products p
         LEFT JOIN stock_ledger l
           ON l.product_id = p.product_id AND l.location = ? AND l.voided = 0
         GROUP BY p.product_id''',
      [location.db],
    );
    return {for (final r in rows) r['pid'] as int: r['qty'] as int};
  }

  static Future<int> stock(DatabaseExecutor db, int productId, Loc location) async {
    final rows = await db.rawQuery(
      '''SELECT COALESCE(SUM(qty_change), 0) AS qty FROM stock_ledger
         WHERE product_id = ? AND location = ? AND voided = 0''',
      [productId, location.db],
    );
    return rows.first['qty'] as int;
  }

  /// Opening / movements for one day and location, for every product.
  /// opening = everything before [day] (counts included, so a counted day resets stock).
  static Future<Map<int, DayFigures>> dayFigures(
      DatabaseExecutor db, String day, Loc location) async {
    final opening = await db.rawQuery(
      '''SELECT product_id AS pid, SUM(qty_change) AS qty FROM stock_ledger
         WHERE location = ? AND voided = 0 AND event_day < ? GROUP BY product_id''',
      [location.db, day],
    );
    final moves = await db.rawQuery(
      '''SELECT product_id AS pid, event_type AS t, SUM(qty_change) AS qty FROM stock_ledger
         WHERE location = ? AND voided = 0 AND event_day = ?
           AND event_type NOT IN $_notMovement
         GROUP BY product_id, event_type''',
      [location.db, day],
    );
    final open = {for (final r in opening) r['pid'] as int: r['qty'] as int};
    final mv = <int, Map<String, int>>{};
    for (final r in moves) {
      (mv[r['pid'] as int] ??= {})[r['t'] as String] = r['qty'] as int;
    }
    final ids = await db.rawQuery('SELECT product_id AS pid FROM products');
    return {
      for (final r in ids)
        r['pid'] as int:
            DayFigures(open[r['pid'] as int] ?? 0, mv[r['pid'] as int] ?? const {}),
    };
  }

  /// Latest count date per product (in any of [locations]) that is on or after [day].
  /// A counted day is closed: new movements dated on/before it are refused.
  /// Returns product_id -> 'YYYY-MM-DD' of the latest count.
  static Future<Map<int, String>> closedProducts(
    DatabaseExecutor db,
    Iterable<int> productIds,
    String day, [
    List<Loc> locations = const [Loc.wh, Loc.sale],
  ]) async {
    final ids = productIds.toSet().toList();
    if (ids.isEmpty) return {};
    final inIds = List.filled(ids.length, '?').join(',');
    final inLocs = List.filled(locations.length, '?').join(',');
    final rows = await db.rawQuery(
      '''SELECT product_id AS pid, MAX(inventory_date) AS d FROM daily_counts
         WHERE product_id IN ($inIds) AND location IN ($inLocs)
         GROUP BY product_id HAVING MAX(inventory_date) >= ?''',
      [...ids, ...locations.map((l) => l.db), day],
    );
    return {for (final r in rows) r['pid'] as int: r['d'] as String};
  }

  /// Throws [RuleException.dayClosed] if any product's day is closed.
  static Future<void> requireOpenDay(
    DatabaseExecutor db,
    Map<int, String> productNames,
    String day, [
    List<Loc> locations = const [Loc.wh, Loc.sale],
  ]) async {
    final closed = await closedProducts(db, productNames.keys, day, locations);
    if (closed.isNotEmpty) {
      final pid = closed.keys.first;
      throw RuleException(
          RuleCode.dayClosed, {'product': productNames[pid]!, 'countDate': closed[pid]!});
    }
  }

  /// Throws [RuleException.notEnoughStock] if [qty] is more than the stock in [location].
  static Future<void> requireStock(
      DatabaseExecutor db, int productId, String name, Loc location, int qty) async {
    final have = await stock(db, productId, location);
    if (qty > have) {
      throw RuleException(RuleCode.notEnoughStock,
          {'product': name, 'have': have, 'wanted': qty, 'location': location.db});
    }
  }

  // ---------------------------------------------------------------- reversal

  /// Undo ledger rows (a void or delete). [rows] are the live ledger rows being removed.
  ///
  /// * Day NOT counted: stock goes back. If that would make stock negative, refuse.
  /// * Day already counted: the count is the truth, so current stock must not change.
  ///   The rows are voided (reports are corrected) and a `count_adjust` row of the opposite
  ///   sign is written on the same day to keep stock where the count put it. The saved
  ///   count then shows "stale" until it is saved again.
  ///
  /// Returns true if any row was on a counted day.
  static Future<bool> reverse(
    DatabaseExecutor db,
    List<Map<String, Object?>> rows,
    Map<int, String> productNames,
  ) async {
    // net effect of removing the rows, per product and location
    final delta = <(int, String), int>{};
    final counted = <(int, String), bool>{};
    for (final r in rows) {
      final key = (r['product_id'] as int, r['location'] as String);
      delta[key] = (delta[key] ?? 0) - (r['qty_change'] as int);
      final loc = Loc.fromDb(r['location'] as String);
      final closed = await closedProducts(
          db, [r['product_id'] as int], r['event_day'] as String, [loc]);
      if (closed.isNotEmpty) counted[key] = true;
    }

    // safety: an uncounted removal must not drive stock below zero
    for (final e in delta.entries) {
      if (counted[e.key] == true || e.value >= 0) continue;
      final loc = Loc.fromDb(e.key.$2);
      final have = await stock(db, e.key.$1, loc);
      if (have + e.value < 0) {
        throw RuleException(RuleCode.wouldGoNegative, {
          'product': productNames[e.key.$1] ?? '#${e.key.$1}',
          'have': have,
          'location': loc.db,
        });
      }
    }

    var anyCounted = false;
    for (final r in rows) {
      await db.update('stock_ledger', {'voided': 1},
          where: 'ledger_id = ?', whereArgs: [r['ledger_id']]);
      final key = (r['product_id'] as int, r['location'] as String);
      if (counted[key] == true) {
        anyCounted = true;
        await db.insert('stock_ledger', {
          'product_id': r['product_id'],
          'location': r['location'],
          'qty_change': r['qty_change'], // same sign: cancels the effect of the void
          'event_type': EventType.countAdjust,
          'event_date': r['event_date'],
          'event_day': r['event_day'],
          'note': 'void of ledger ${r['ledger_id']} on counted day',
        });
      }
    }
    return anyCounted;
  }
}