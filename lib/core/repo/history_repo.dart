import 'package:sqflite_common/sqlite_api.dart';

class HistoryItem {
  final String label;
  final int quantity;
  final int price;
  final int productId;
  const HistoryItem(this.label, this.quantity, this.price, {this.productId = 0});
}

/// One moved line (WH to Sale) in the transfer history.
class TransferHistoryRecord {
  final int groupId;
  final String date;
  final String label;
  final int productId;
  final int quantity;
  final String? note;
  const TransferHistoryRecord(this.groupId, this.date, this.label, this.productId, this.quantity, this.note);
}

/// One sale or purchase, for the history lists.
class HistoryRecord {
  final int id;
  final String date; // 'YYYY-MM-DD HH:MM:SS'
  final int total;
  final bool voided;
  final String? detail; // payment method (sale) or supplier (purchase)
  final List<HistoryItem> items;
  final int? supplierId;
  final String? note;
  const HistoryRecord(this.id, this.date, this.total, this.voided, this.detail, this.items,
      {this.supplierId, this.note});
}

/// Read-only lists of past sales and purchases, newest first.
class HistoryRepo {
  final Database db;
  const HistoryRepo(this.db);

  Future<List<HistoryRecord>> sales({int limit = 300}) async {
    final heads = await db.rawQuery(
        'SELECT sale_id AS id, sale_date AS d, total_amount AS total, payment_method AS detail, status '
        'FROM sales ORDER BY sale_date DESC, sale_id DESC LIMIT ?',
        [limit]);
    return _build(heads, 'sale_items', 'sale_id', 'unit_price');
  }

  /// Number of completed sales on one day ('YYYY-MM-DD').
  Future<int> salesCountOn(String day) async {
    final r = await db.rawQuery(
        "SELECT COUNT(*) AS c FROM sales WHERE status = 'completed' AND substr(sale_date, 1, 10) = ?",
        [day]);
    return r.first['c'] as int;
  }

  Future<List<HistoryRecord>> purchases({int limit = 300}) async {
    final heads = await db.rawQuery(
        'SELECT pu.purchase_id AS id, pu.purchase_date AS d, pu.total_amount AS total, '
        's.supplier_name AS detail, pu.supplier_id AS sid, pu.description AS note, pu.status AS status '
        'FROM purchases pu LEFT JOIN suppliers s ON s.supplier_id = pu.supplier_id '
        'ORDER BY pu.purchase_date DESC, pu.purchase_id DESC LIMIT ?',
        [limit]);
    return _build(heads, 'purchase_items', 'purchase_id', 'unit_price');
  }

  Future<List<HistoryRecord>> _build(
      List<Map<String, Object?>> heads, String itemTable, String fk, String priceCol) async {
    if (heads.isEmpty) return const [];
    final ids = heads.map((h) => h['id'] as int).join(',');
    final rows = await db.rawQuery(
        'SELECT i.$fk AS rid, i.product_id AS pid, p.product_name AS name, sz.name AS size, i.quantity AS qty, '
        'i.$priceCol AS price FROM $itemTable i '
        'JOIN products p ON p.product_id = i.product_id '
        'LEFT JOIN size_types sz ON sz.size_type_id = p.size_type_id '
        'WHERE i.$fk IN ($ids) ORDER BY i.rowid');
    final byRecord = <int, List<HistoryItem>>{};
    for (final r in rows) {
      final label = r['size'] == null ? '${r['name']}' : '${r['name']} ${r['size']}';
      (byRecord[r['rid'] as int] ??= []).add(HistoryItem(label, r['qty'] as int, r['price'] as int, productId: r['pid'] as int));
    }
    return [
      for (final h in heads)
        HistoryRecord(h['id'] as int, h['d'] as String, h['total'] as int, h['status'] == 'voided',
            h['detail'] as String?, byRecord[h['id'] as int] ?? const [],
            supplierId: h['sid'] as int?, note: h['note'] as String?),
    ];
  }

  /// Moved lines, newest first.
  Future<List<TransferHistoryRecord>> transfers({int limit = 300}) async {
    final rows = await db.rawQuery(
        'SELECT l.group_id AS g, l.event_date AS d, l.product_id AS pid, p.product_name AS name, '
        'sz.name AS size, l.qty_change AS q, l.note AS note '
        'FROM stock_ledger l JOIN products p ON p.product_id = l.product_id '
        'LEFT JOIN size_types sz ON sz.size_type_id = p.size_type_id '
        "WHERE l.event_type = 'transfer_in' AND l.voided = 0 "
        'ORDER BY l.event_date DESC, l.ledger_id DESC LIMIT ?',
        [limit]);
    return [
      for (final r in rows)
        TransferHistoryRecord(
            r['g'] as int,
            r['d'] as String,
            r['size'] == null ? '${r['name']}' : '${r['name']} ${r['size']}',
            r['pid'] as int,
            r['q'] as int,
            r['note'] as String?),
    ];
  }
}