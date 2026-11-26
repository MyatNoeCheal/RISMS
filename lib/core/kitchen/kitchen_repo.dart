import 'package:sqflite_common/sqlite_api.dart';

import 'kitchen_models.dart';
import 'kitchen_service.dart';

/// Read-only kitchen lists for the screens.
class KitchenRepo {
  final Database db;
  const KitchenRepo(this.db);

  /// Every item with its WH stock and its value at the latest purchase price.
  /// Hidden items appear only while they still have stock.
  Future<List<KStockRow>> stockRows() async {
    final rows = await db.rawQuery('''
      SELECT i.*,
        COALESCE((SELECT SUM(l.qty_milli) FROM k_ledger l
                  WHERE l.item_id = i.item_id AND l.location = 'wh' AND l.voided = 0), 0) AS wh,
        COALESCE((SELECT SUM(l.qty_milli) FROM k_ledger l
                  WHERE l.item_id = i.item_id AND l.location = 'kitchen' AND l.voided = 0), 0) AS kit,
        COALESCE((SELECT SUM(l.qty_milli) FROM k_ledger l
                  WHERE l.item_id = i.item_id AND l.location = 'bbq' AND l.voided = 0), 0) AS bbq,
        COALESCE((SELECT SUM(l.qty_milli) FROM k_ledger l
                  WHERE l.item_id = i.item_id AND l.location = 'staff' AND l.voided = 0), 0) AS stf,
        COALESCE((SELECT SUM(l.qty_milli) FROM k_ledger l
                  WHERE l.item_id = i.item_id AND l.location = 'juice' AND l.voided = 0), 0) AS jui,
        COALESCE((SELECT SUM(l.qty_milli) FROM k_ledger l
                  WHERE l.item_id = i.item_id AND l.location = 'pounded' AND l.voided = 0), 0) AS pnd,
        COALESCE((SELECT pi.unit_price FROM k_purchase_items pi
                  JOIN k_purchases pu ON pu.purchase_id = pi.purchase_id
                  WHERE pi.item_id = i.item_id AND pu.status = 'completed'
                  ORDER BY pu.purchase_date DESC, pi.purchase_item_id DESC LIMIT 1), 0) AS price
      FROM k_items i
      ORDER BY i.kind DESC, COALESCE(i.grp, i.kind), i.item_name COLLATE NOCASE''');
    final out = <KStockRow>[];
    for (final r in rows) {
      final item = KitchenService.itemFromRow(r);
      final wh = r['wh'] as int;
      final kit = r['kit'] as int;
      final bbq = r['bbq'] as int;
      final stf = r['stf'] as int;
      final jui = r['jui'] as int;
      final pnd = r['pnd'] as int;
      if (!item.active && wh == 0 && kit == 0 && bbq == 0 && stf == 0 && jui == 0 && pnd == 0) continue;
      final value = (wh * (r['price'] as int) + item.factorMilli ~/ 2) ~/ item.factorMilli;
      out.add(KStockRow(item, wh, value,
          kitchenMilli: kit,
          bbqMilli: bbq,
          staffMilli: stf,
          juiceMilli: jui,
          poundedMilli: pnd,
          price: r['price'] as int));
    }
    return out;
  }

  Future<List<KPurchaseRecord>> purchases({int limit = 300}) async {
    final heads = await db.rawQuery(
        'SELECT pu.purchase_id AS id, pu.purchase_date AS d, pu.total_amount AS total, '
        's.supplier_name AS supplier, pu.supplier_id AS sid, pu.description AS note, pu.status AS status '
        'FROM k_purchases pu LEFT JOIN suppliers s ON s.supplier_id = pu.supplier_id '
        'ORDER BY pu.purchase_date DESC, pu.purchase_id DESC LIMIT ?',
        [limit]);
    if (heads.isEmpty) return const [];
    final ids = heads.map((h) => h['id'] as int).join(',');
    final rows = await db.rawQuery(
        'SELECT pi.purchase_id AS rid, pi.item_id AS iid, i.item_name AS name, i.buy_unit AS unit, '
        'pi.buy_qty_milli AS qty, pi.unit_price AS price '
        'FROM k_purchase_items pi JOIN k_items i ON i.item_id = pi.item_id '
        'WHERE pi.purchase_id IN ($ids) ORDER BY pi.purchase_item_id');
    final byRecord = <int, List<KPurchaseItem>>{};
    for (final r in rows) {
      (byRecord[r['rid'] as int] ??= []).add(
          KPurchaseItem(r['name'] as String, r['unit'] as String, r['qty'] as int, r['price'] as int,
              itemId: r['iid'] as int));
    }
    return [
      for (final h in heads)
        KPurchaseRecord(h['id'] as int, h['d'] as String, h['total'] as int, h['status'] == 'voided',
            h['supplier'] as String?, byRecord[h['id'] as int] ?? const [],
            supplierId: h['sid'] as int?, note: h['note'] as String?),
    ];
  }

  /// Moved lines, newest first.
  Future<List<KTransferRecord>> transfers({int limit = 300}) async {
    final rows = await db.rawQuery(
        'SELECT l.group_id AS g, l.item_id AS iid, l.event_date AS d, i.item_name AS name, i.use_unit AS unit, '
        'l.qty_milli AS q, l.location AS loc, l.voided AS v, l.note AS note '
        'FROM k_ledger l JOIN k_items i ON i.item_id = l.item_id '
        "WHERE l.event_type = 'transfer_in' "
        'ORDER BY l.event_date DESC, l.ledger_id DESC LIMIT ?',
        [limit]);
    return [
      for (final r in rows)
        KTransferRecord(r['g'] as int, r['d'] as String, r['name'] as String, r['unit'] as String,
            r['q'] as int, KLoc.fromDb(r['loc'] as String), r['v'] == 1, r['note'] as String?,
            itemId: r['iid'] as int),
    ];
  }

  /// Price per buying unit of the most recent completed purchase of an item (0 if none).
  Future<int> lastPrice(int itemId) async {
    final r = await db.rawQuery(
        'SELECT pi.unit_price AS p FROM k_purchase_items pi '
        'JOIN k_purchases pu ON pu.purchase_id = pi.purchase_id '
        "WHERE pi.item_id = ? AND pu.status = 'completed' "
        'ORDER BY pu.purchase_date DESC, pi.purchase_item_id DESC LIMIT 1',
        [itemId]);
    return r.isEmpty ? 0 : r.first['p'] as int;
  }

  /// Total spent on completed purchases between two days ('YYYY-MM-DD', inclusive).
  Future<int> purchaseTotal(String from, String to) async {
    final r = await db.rawQuery(
        "SELECT COALESCE(SUM(total_amount), 0) AS t FROM k_purchases "
        "WHERE status = 'completed' AND substr(purchase_date, 1, 10) BETWEEN ? AND ?",
        [from, to]);
    return r.first['t'] as int;
  }
}