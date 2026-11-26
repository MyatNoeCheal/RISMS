import 'package:sqflite_common/sqlite_api.dart';

import '../ledger/ledger.dart';

class CategoryInfo {
  final int id;
  final String name;
  const CategoryInfo(this.id, this.name);
}

class ProductInfo {
  final int id;
  final String name;
  final String? size;
  final int price; // selling price in Ks
  final int categoryId;
  const ProductInfo(this.id, this.name, this.size, this.price, this.categoryId);

  String get label => size == null ? name : '$name $size';
}

/// Read-only lookups for the screens. Writing stock always goes through InventoryService.
class CatalogRepo {
  final Database db;
  const CatalogRepo(this.db);

  Future<List<ProductInfo>> products() async {
    final rows = await db.rawQuery('''
      SELECT p.product_id AS id, p.product_name AS name, s.name AS size, p.sell_price AS price,
             p.category_id AS cat
      FROM products p LEFT JOIN size_types s ON s.size_type_id = p.size_type_id
      WHERE p.is_active = 1
      ORDER BY p.product_id''');
    return [
      for (final r in rows)
        ProductInfo(r['id'] as int, r['name'] as String, r['size'] as String?, r['price'] as int,
            r['cat'] as int),
    ];
  }

  Future<List<CategoryInfo>> categories() async {
    final rows = await db.query('categories',
        columns: ['category_id', 'category_name'],
        where: 'is_active = 1',
        orderBy: 'category_id');
    return [for (final r in rows) CategoryInfo(r['category_id'] as int, r['category_name'] as String)];
  }

  /// Date ('YYYY-MM-DD') of the latest saved count for [location], or null if never counted.
  Future<String?> lastCountDay(Loc location) async {
    final r = await db.rawQuery(
        'SELECT MAX(inventory_date) AS d FROM daily_counts WHERE location = ?', [location.db]);
    return r.first['d'] as String?;
  }
}