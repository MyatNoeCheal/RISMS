import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/repo/catalog_repo.dart';
import 'package:bar_inventory/core/ledger/ledger.dart';
import 'package:bar_inventory/core/services/inventory_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test('findOrCreateSupplier reuses a name in any letter case', () async {
    final db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    final svc = InventoryService(db);
    final a = await svc.findOrCreateSupplier('Golden Beverage Co.');
    final b = await svc.findOrCreateSupplier('  golden beverage co.  ');
    final c = await svc.findOrCreateSupplier('Other');
    expect(b, a);
    expect(c, isNot(a));
    await db.close();
  });

  test('lastCountDay is null until a count is saved', () async {
    final db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    final svc = InventoryService(db);
    final repo = CatalogRepo(db);
    expect(await repo.lastCountDay(Loc.wh), isNull);
    final cat = await db.insert('categories', {'category_name': 'D'});
    final pid = await db.insert('products', {'product_name': 'X', 'category_id': cat});
    await svc.recordPurchase(date: DateTime(2026, 10, 1), lines: [PurchaseLine(pid, 5, 100)]);
    await svc.saveCount(day: '2026-10-02', location: Loc.wh, physical: {pid: 5});
    expect(await repo.lastCountDay(Loc.wh), '2026-10-02');
    expect(await repo.lastCountDay(Loc.sale), isNull);
    await db.close();
  });
}