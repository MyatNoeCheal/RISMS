import 'package:sqflite_common/sqlite_api.dart';

import 'kitchen_models.dart';

/// Read-only lists for the kitchen sale screens.
class KitchenSalesRepo {
  final Database db;
  const KitchenSalesRepo(this.db);

  /// Newest first. With [section], only the dishes of that section are listed, a sale without
  /// any is left out, and each total counts only those dishes (with their packing charge).
  Future<List<KSaleRecord>> sales({int limit = 300, KLoc? section}) async {
    final heads = await db.rawQuery(
        'SELECT sale_id AS id, sale_date AS d, total_amount AS total, note, status, order_type AS ot '
        'FROM k_sales ORDER BY sale_date DESC, sale_id DESC LIMIT ?',
        [limit]);
    if (heads.isEmpty) return const [];
    final ids = heads.map((h) => h['id'] as int).join(',');
    final rows = await db.rawQuery(
        'SELECT si.sale_id AS rid, si.menu_id AS mid, m.menu_name AS name, si.qty AS qty, si.unit_price AS price, '
        'si.section AS sec, si.packing_price AS pk '
        'FROM k_sale_items si JOIN k_menu m ON m.menu_id = si.menu_id '
        'WHERE si.sale_id IN ($ids) ORDER BY si.sale_item_id');
    final byRecord = <int, List<KSaleItem>>{};
    for (final r in rows) {
      if (section != null && r['sec'] != section.db) continue;
      (byRecord[r['rid'] as int] ??= []).add(KSaleItem(
          r['name'] as String, r['qty'] as int, r['price'] as int, r['sec'] as String, r['pk'] as int,
          r['mid'] as int));
    }
    return [
      for (final h in heads)
        if (section == null || byRecord.containsKey(h['id'] as int))
          KSaleRecord(
              h['id'] as int,
              h['d'] as String,
              section == null
                  ? h['total'] as int
                  : byRecord[h['id'] as int]!.fold<int>(0, (s, i) => s + i.qty * (i.price + i.packing)),
              h['status'] == 'voided',
              h['note'] as String?,
              byRecord[h['id'] as int] ?? const [],
              takeAway: h['ot'] == 'take'),
    ];
  }

  /// Total of completed sales between two days ('YYYY-MM-DD', inclusive), packing included.
  Future<int> salesTotal(String from, String to, {KLoc? section}) async {
    final r = await db.rawQuery(
        'SELECT COALESCE(SUM(si.qty * (si.unit_price + si.packing_price)), 0) AS t FROM k_sale_items si '
        'JOIN k_sales s ON s.sale_id = si.sale_id '
        "WHERE s.status = 'completed' AND substr(s.sale_date, 1, 10) BETWEEN ? AND ? "
        '${section == null ? '' : 'AND si.section = ?'}',
        [from, to, if (section != null) section.db]);
    return r.first['t'] as int;
  }
}