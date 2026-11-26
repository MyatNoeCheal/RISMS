import 'package:sqflite_common/sqlite_api.dart';

import '../errors.dart';
import '../ledger/ledger.dart';

class ProductRow {
  final int id;
  final String name;
  final int categoryId;
  final String categoryName;
  final int? sizeId;
  final String? sizeName;
  final int price;
  final bool active;
  const ProductRow(this.id, this.name, this.categoryId, this.categoryName, this.sizeId,
      this.sizeName, this.price, this.active);

  String get label => sizeName == null ? name : '$name $sizeName';
}

/// A category or a size, with how many active products use it.
class NamedRow {
  final int id;
  final String name;
  final bool active;
  final int products;
  const NamedRow(this.id, this.name, this.active, this.products);
}

class _Named {
  final String table;
  final String idCol;
  final String nameCol;
  final String productCol; // column in `products` that points here
  const _Named(this.table, this.idCol, this.nameCol, this.productCol);
}

const _categories = _Named('categories', 'category_id', 'category_name', 'category_id');
const _sizes = _Named('size_types', 'size_type_id', 'name', 'size_type_id');

/// Adds, edits and deletes products, categories and sizes. Only an item with no history can
/// be deleted. Anything that was ever bought, sold or counted is made inactive instead, so old
/// sales and stock history keep their names.
class CatalogService {
  final Database db;
  const CatalogService(this.db);

  // ------------------------------------------------------------------ reading

  Future<List<ProductRow>> productRows() async {
    final rows = await db.rawQuery('''
      SELECT p.product_id AS id, p.product_name AS name, p.category_id AS cat,
             c.category_name AS catName, p.size_type_id AS sz, s.name AS szName,
             p.sell_price AS price, p.is_active AS active
      FROM products p
      JOIN categories c ON c.category_id = p.category_id
      LEFT JOIN size_types s ON s.size_type_id = p.size_type_id
      ORDER BY p.is_active DESC, c.category_id, p.product_name''');
    return [
      for (final r in rows)
        ProductRow(r['id'] as int, r['name'] as String, r['cat'] as int, r['catName'] as String,
            r['sz'] as int?, r['szName'] as String?, r['price'] as int, r['active'] == 1),
    ];
  }

  Future<List<NamedRow>> categoryRows() => _namedRows(_categories);
  Future<List<NamedRow>> sizeRows() => _namedRows(_sizes);

  Future<List<NamedRow>> _namedRows(_Named n) async {
    final rows = await db.rawQuery('''
      SELECT t.${n.idCol} AS id, t.${n.nameCol} AS name, t.is_active AS active,
             (SELECT COUNT(*) FROM products p
              WHERE p.${n.productCol} = t.${n.idCol} AND p.is_active = 1) AS used
      FROM ${n.table} t
      ORDER BY t.is_active DESC, t.${n.idCol}''');
    return [
      for (final r in rows)
        NamedRow(r['id'] as int, r['name'] as String, r['active'] == 1, r['used'] as int),
    ];
  }

  // -------------------------------------------------- categories and sizes

  Future<int> addCategory(String name) async {
    final nm = _requireName(name);
    await _checkDuplicate(_categories, nm, -1);
    return db.insert('categories', {'category_name': nm});
  }

  Future<void> renameCategory(int id, String name) => _rename(_categories, id, name);
  Future<void> deleteCategory(int id) => _delete(_categories, id);
  Future<void> setCategoryActive(int id, bool active) => _setActive(_categories, id, active);

  Future<int> addSize(String name) async {
    final nm = _requireName(name);
    await _checkDuplicate(_sizes, nm, -1);
    // `code` is a short unique tag kept for older data; it is made from the name
    var base = nm.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (base.isEmpty) base = 'SIZE';
    if (base.length > 8) base = base.substring(0, 8);
    var code = base;
    var i = 2;
    while ((await db.query('size_types', where: 'code = ?', whereArgs: [code])).isNotEmpty) {
      code = '$base$i';
      i++;
    }
    return db.insert('size_types', {'name': nm, 'code': code});
  }

  Future<void> renameSize(int id, String name) => _rename(_sizes, id, name);
  Future<void> deleteSize(int id) => _delete(_sizes, id);
  Future<void> setSizeActive(int id, bool active) => _setActive(_sizes, id, active);

  String _requireName(String name) {
    final n = name.trim();
    if (n.isEmpty) throw const RuleException(RuleCode.nameRequired);
    return n;
  }

  Future<void> _checkDuplicate(_Named n, String name, int exceptId) async {
    final rows = await db.rawQuery(
        'SELECT 1 FROM ${n.table} WHERE ${n.nameCol} = ? COLLATE NOCASE AND ${n.idCol} != ? LIMIT 1',
        [name, exceptId]);
    if (rows.isNotEmpty) throw const RuleException(RuleCode.duplicateName);
  }

  Future<void> _rename(_Named n, int id, String name) async {
    final nm = _requireName(name);
    await _checkDuplicate(n, nm, id);
    await db.update(n.table, {n.nameCol: nm}, where: '${n.idCol} = ?', whereArgs: [id]);
  }

  /// A category or size can go only when no product (active or hidden) uses it.
  Future<void> _delete(_Named n, int id) async {
    final rows = await db.query(n.table, columns: [n.nameCol], where: '${n.idCol} = ?', whereArgs: [id]);
    if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    final used = (await db.rawQuery(
            'SELECT COUNT(*) AS c FROM products WHERE ${n.productCol} = ?', [id]))
        .first['c'] as int;
    if (used > 0) throw RuleException(RuleCode.hasProducts, {'name': '${rows.first[n.nameCol]}'});
    await db.delete(n.table, where: '${n.idCol} = ?', whereArgs: [id]);
  }

  Future<void> _setActive(_Named n, int id, bool active) async {
    if (!active) {
      final used = (await db.rawQuery(
              'SELECT COUNT(*) AS c FROM products WHERE ${n.productCol} = ? AND is_active = 1', [id]))
          .first['c'] as int;
      if (used > 0) {
        final name = (await db.query(n.table,
                columns: [n.nameCol], where: '${n.idCol} = ?', whereArgs: [id]))
            .first[n.nameCol];
        throw RuleException(RuleCode.inUse, {'name': '$name'});
      }
    }
    await db.update(n.table, {'is_active': active ? 1 : 0},
        where: '${n.idCol} = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------- suppliers

  /// Suppliers; the count is how many purchases (any status) point at each one.
  Future<List<NamedRow>> supplierRows() async {
    final rows = await db.rawQuery('''
      SELECT s.supplier_id AS id, s.supplier_name AS name, s.is_active AS active,
             (SELECT COUNT(*) FROM purchases p WHERE p.supplier_id = s.supplier_id) AS used
      FROM suppliers s
      ORDER BY s.is_active DESC, s.supplier_id''');
    return [
      for (final r in rows)
        NamedRow(r['id'] as int, r['name'] as String, r['active'] == 1, r['used'] as int),
    ];
  }

  Future<int> addSupplier(String name) async {
    final nm = _requireName(name);
    await _checkSupplierDuplicate(nm, -1);
    return db.insert('suppliers', {'supplier_name': nm});
  }

  Future<void> renameSupplier(int id, String name) async {
    final nm = _requireName(name);
    await _checkSupplierDuplicate(nm, id);
    await db.update('suppliers', {'supplier_name': nm}, where: 'supplier_id = ?', whereArgs: [id]);
  }

  Future<void> setSupplierActive(int id, bool active) =>
      db.update('suppliers', {'is_active': active ? 1 : 0}, where: 'supplier_id = ?', whereArgs: [id]);

  /// A supplier with purchases (even voided ones) cannot be deleted: hide it instead.
  Future<void> deleteSupplier(int id) async {
    final rows = await db.query('suppliers',
        columns: ['supplier_name'], where: 'supplier_id = ?', whereArgs: [id]);
    if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    final used = (await db.rawQuery('SELECT COUNT(*) AS c FROM purchases WHERE supplier_id = ?', [id]))
        .first['c'] as int;
    if (used > 0) {
      throw RuleException(RuleCode.hasHistory, {'name': '${rows.first['supplier_name']}'});
    }
    await db.delete('suppliers', where: 'supplier_id = ?', whereArgs: [id]);
  }

  Future<void> _checkSupplierDuplicate(String name, int exceptId) async {
    final rows = await db.rawQuery(
        'SELECT 1 FROM suppliers WHERE supplier_name = ? COLLATE NOCASE AND supplier_id != ? LIMIT 1',
        [name, exceptId]);
    if (rows.isNotEmpty) throw const RuleException(RuleCode.duplicateName);
  }

  // ----------------------------------------------------------------- products

  Future<int> addProduct({
    required String name,
    required int categoryId,
    int? sizeId,
    required int price,
  }) async {
    final nm = _requireName(name);
    if (price < 0) throw const RuleException(RuleCode.invalidPrice);
    await _checkProductDuplicate(nm, categoryId, sizeId, -1);
    return db.insert('products', {
      'product_name': nm,
      'category_id': categoryId,
      'size_type_id': sizeId,
      'sell_price': price,
    });
  }

  Future<void> updateProduct({
    required int id,
    required String name,
    required int categoryId,
    int? sizeId,
    required int price,
  }) async {
    final nm = _requireName(name);
    if (price < 0) throw const RuleException(RuleCode.invalidPrice);
    await _checkProductDuplicate(nm, categoryId, sizeId, id);
    await db.update(
      'products',
      {'product_name': nm, 'category_id': categoryId, 'size_type_id': sizeId, 'sell_price': price},
      where: 'product_id = ?',
      whereArgs: [id],
    );
  }

  /// Hiding a product that still has stock would hide that stock from the counts,
  /// so it is refused until the stock is down to zero.
  Future<void> setProductActive(int id, bool active) async {
    if (!active) {
      final have = await Ledger.stock(db, id, Loc.wh) + await Ledger.stock(db, id, Loc.sale);
      if (have > 0) {
        final name = (await db.query('products',
                columns: ['product_name'], where: 'product_id = ?', whereArgs: [id]))
            .first['product_name'];
        throw RuleException(RuleCode.stillInStock, {'product': '$name', 'have': have});
      }
    }
    await db.update('products', {'is_active': active ? 1 : 0},
        where: 'product_id = ?', whereArgs: [id]);
  }

  /// Deletes a product that was never bought, sold, counted or moved. Otherwise it is refused
  /// and the product should be hidden (inactive) instead.
  Future<void> deleteProduct(int id) async {
    final rows = await db.query('products',
        columns: ['product_name'], where: 'product_id = ?', whereArgs: [id]);
    if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    for (final t in const ['stock_ledger', 'sale_items', 'purchase_items', 'daily_counts']) {
      final c = (await db.rawQuery('SELECT COUNT(*) AS c FROM $t WHERE product_id = ?', [id]))
          .first['c'] as int;
      if (c > 0) {
        throw RuleException(RuleCode.hasHistory, {'name': '${rows.first['product_name']}'});
      }
    }
    await db.delete('products', where: 'product_id = ?', whereArgs: [id]);
  }

  Future<void> _checkProductDuplicate(String name, int categoryId, int? sizeId, int exceptId) async {
    final rows = await db.rawQuery(
        '''SELECT 1 FROM products
           WHERE product_name = ? COLLATE NOCASE AND category_id = ?
             AND IFNULL(size_type_id, 0) = ? AND product_id != ? LIMIT 1''',
        [name, categoryId, sizeId ?? 0, exceptId]);
    if (rows.isNotEmpty) throw const RuleException(RuleCode.duplicateName);
  }
}