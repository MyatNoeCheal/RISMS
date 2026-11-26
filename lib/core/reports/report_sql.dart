/// SQL for the reports. Every statement takes [from, to] ('YYYY-MM-DD') unless noted.
/// Voided sales and purchases are left out; voided ledger rows are left out.
class ReportSql {
  static const salesByProduct = '''
    SELECT p.product_id AS pid, p.product_name AS name, sz.name AS size,
           SUM(si.quantity) AS qty,
           SUM(si.quantity * si.unit_price) AS rev,
           SUM(si.quantity * si.unit_cost) AS cost
    FROM sale_items si
    JOIN sales s ON s.sale_id = si.sale_id
    JOIN products p ON p.product_id = si.product_id
    LEFT JOIN size_types sz ON sz.size_type_id = p.size_type_id
    WHERE s.status = 'completed' AND substr(s.sale_date, 1, 10) BETWEEN ? AND ?
    GROUP BY p.product_id
    ORDER BY rev DESC, name''';

  static const salesByDay = '''
    SELECT substr(s.sale_date, 1, 10) AS d,
           SUM(si.quantity * si.unit_price) AS rev,
           SUM(si.quantity) AS units
    FROM sale_items si
    JOIN sales s ON s.sale_id = si.sale_id
    WHERE s.status = 'completed' AND substr(s.sale_date, 1, 10) BETWEEN ? AND ?
    GROUP BY d''';

  static const purchasesByDay = '''
    SELECT substr(pu.purchase_date, 1, 10) AS d,
           SUM(pi.quantity * pi.unit_price) AS amount
    FROM purchase_items pi
    JOIN purchases pu ON pu.purchase_id = pi.purchase_id
    WHERE pu.status = 'completed' AND substr(pu.purchase_date, 1, 10) BETWEEN ? AND ?
    GROUP BY d''';

  static const countDiffByDay = '''
    SELECT inventory_date AS d, SUM(difference) AS diff
    FROM daily_counts
    WHERE inventory_date BETWEEN ? AND ?
    GROUP BY d''';

  static const purchaseLines = '''
    SELECT substr(pu.purchase_date, 1, 10) AS d,
           COALESCE(su.supplier_name, '') AS supplier,
           p.product_name AS name, sz.name AS size,
           pi.quantity AS qty, pi.unit_price AS cost
    FROM purchase_items pi
    JOIN purchases pu ON pu.purchase_id = pi.purchase_id
    LEFT JOIN suppliers su ON su.supplier_id = pu.supplier_id
    JOIN products p ON p.product_id = pi.product_id
    LEFT JOIN size_types sz ON sz.size_type_id = p.size_type_id
    WHERE pu.status = 'completed' AND substr(pu.purchase_date, 1, 10) BETWEEN ? AND ?
    ORDER BY pu.purchase_date, pi.purchase_item_id''';

  static const transfers = '''
    SELECT l.event_day AS d, p.product_name AS name, sz.name AS size,
           l.qty_change AS qty, l.note AS note
    FROM stock_ledger l
    JOIN products p ON p.product_id = l.product_id
    LEFT JOIN size_types sz ON sz.size_type_id = p.size_type_id
    WHERE l.voided = 0 AND l.event_type = 'transfer_in' AND l.event_day BETWEEN ? AND ?
    ORDER BY l.event_date, l.ledger_id''';

  /// No parameters: current stock and latest purchase cost of every product.
  static const stockNow = '''
    SELECT p.product_id AS pid, p.product_name AS name, sz.name AS size, p.is_active AS active,
      (SELECT COALESCE(SUM(l.qty_change), 0) FROM stock_ledger l
        WHERE l.product_id = p.product_id AND l.location = 'wh' AND l.voided = 0) AS wh,
      (SELECT COALESCE(SUM(l.qty_change), 0) FROM stock_ledger l
        WHERE l.product_id = p.product_id AND l.location = 'sale' AND l.voided = 0) AS sale,
      COALESCE((SELECT pi.unit_price FROM purchase_items pi
        JOIN purchases pu ON pu.purchase_id = pi.purchase_id
        WHERE pi.product_id = p.product_id AND pu.status = 'completed'
        ORDER BY pu.purchase_date DESC, pi.purchase_item_id DESC LIMIT 1), 0) AS cost
    FROM products p
    LEFT JOIN size_types sz ON sz.size_type_id = p.size_type_id
    ORDER BY p.product_id''';

  static const salesByMonth = '''
    SELECT substr(s.sale_date, 1, 7) AS m,
           SUM(si.quantity * si.unit_price) AS rev,
           SUM(si.quantity * si.unit_cost) AS cost
    FROM sale_items si
    JOIN sales s ON s.sale_id = si.sale_id
    WHERE s.status = 'completed' AND substr(s.sale_date, 1, 10) BETWEEN ? AND ?
    GROUP BY m''';

  static const purchasesByMonth = '''
    SELECT substr(pu.purchase_date, 1, 7) AS m,
           SUM(pi.quantity * pi.unit_price) AS amount
    FROM purchase_items pi
    JOIN purchases pu ON pu.purchase_id = pi.purchase_id
    WHERE pu.status = 'completed' AND substr(pu.purchase_date, 1, 10) BETWEEN ? AND ?
    GROUP BY m''';
}