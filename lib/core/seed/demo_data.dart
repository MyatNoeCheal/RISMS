import 'package:sqflite_common/sqlite_api.dart';

import '../services/inventory_service.dart';

/// Sample products and stock so the screens have something to show.
/// Runs only when the products table is empty, and the app calls it in debug builds only.
Future<void> loadDemoDataIfEmpty(Database db) async {
  final count = (await db.rawQuery('SELECT COUNT(*) AS c FROM products')).first['c'] as int;
  if (count > 0) return;

  Future<int> category(String name) => db.insert('categories', {'category_name': name});
  final beer = await category('Beer');
  final whisky = await category('Whisky');
  final soft = await category('Soft drinks');
  final water = await category('Water');

  Future<int> size(String code, String name) =>
      db.insert('size_types', {'code': code, 'name': name});
  final bottle = await size('BTL', 'Bottle');
  final smallCan = await size('SCAN', 'Small can');
  final can = await size('CAN', 'Can');
  final liter = await size('1L', '1 Liter');

  // name, category, size, selling price, cost, units into WH, units moved to Sale
  final items = <(String, int, int, int, int, int, int)>[
    ('Myanmar', beer, bottle, 3000, 1900, 96, 21),
    ('Tiger', beer, smallCan, 3500, 2100, 72, 15),
    ('Heineken', beer, smallCan, 3500, 2450, 3, 3),
    ('Chivas', whisky, liter, 90000, 75000, 5, 1),
    ('Coke', soft, can, 1200, 750, 24, 18),
    ('Sprite', soft, can, 1200, 750, 24, 20),
    ('Water', water, liter, 500, 300, 60, 36),
  ];

  final ids = <int>[];
  for (final it in items) {
    ids.add(await db.insert('products', {
      'product_name': it.$1,
      'category_id': it.$2,
      'size_type_id': it.$3,
      'sell_price': it.$4,
    }));
  }

  final svc = InventoryService(db);
  final now = DateTime.now();
  await svc.recordPurchase(
    date: now,
    lines: [for (var i = 0; i < items.length; i++) PurchaseLine(ids[i], items[i].$6, items[i].$5)],
  );
  await svc.transfer(
    date: now,
    lines: [for (var i = 0; i < items.length; i++) TransferLine(ids[i], items[i].$7)],
  );
}