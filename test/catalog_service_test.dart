import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/services/catalog_service.dart';
import 'package:bar_inventory/core/services/inventory_service.dart';
import 'package:bar_inventory/core/services/pin_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late CatalogService svc;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    svc = CatalogService(db);
  });
  tearDown(() => db.close());

  Future<void> expectRule(Future<void> Function() f, RuleCode code) async {
    try {
      await f();
    } on RuleException catch (e) {
      expect(e.code, code);
      return;
    }
    fail('expected RuleException($code)');
  }

  test('categories: add, reject duplicates in any letter case, rename', () async {
    final beer = await svc.addCategory('  Beer ');
    await expectRule(() => svc.addCategory('beer'), RuleCode.duplicateName);
    await expectRule(() => svc.addCategory('   '), RuleCode.nameRequired);
    await svc.renameCategory(beer, 'Beers');
    expect((await svc.categoryRows()).single.name, 'Beers');
    await svc.renameCategory(beer, 'beers'); // renaming to itself is fine
  });

  test('sizes get a unique code even for similar or non-latin names', () async {
    await svc.addSize('Small can');
    await svc.addSize('Small-can!'); // same code base, must still insert
    await svc.addSize('ပုလင်း'); // no latin letters at all
    final codes = (await db.query('size_types', columns: ['code'])).map((r) => r['code']).toSet();
    expect(codes.length, 3);
  });

  test('products: add, duplicates, price rule, update', () async {
    final cat = await svc.addCategory('Drinks');
    final can = await svc.addSize('Can');
    final id = await svc.addProduct(name: 'Coke', categoryId: cat, sizeId: can, price: 1200);
    await expectRule(
        () => svc.addProduct(name: 'COKE', categoryId: cat, sizeId: can, price: 1), RuleCode.duplicateName);
    // same name with a different size is a different product
    await svc.addProduct(name: 'Coke', categoryId: cat, sizeId: null, price: 3000);
    await expectRule(
        () => svc.addProduct(name: 'X', categoryId: cat, price: -1), RuleCode.invalidPrice);

    await svc.updateProduct(id: id, name: 'Coke', categoryId: cat, sizeId: can, price: 1300);
    final row = (await svc.productRows()).firstWhere((r) => r.id == id);
    expect(row.price, 1300);
    expect(row.label, 'Coke Can');
  });

  test('a product with stock cannot be hidden; with no stock it can, and comes back', () async {
    final cat = await svc.addCategory('Drinks');
    final id = await svc.addProduct(name: 'Coke', categoryId: cat, price: 1200);
    await InventoryService(db)
        .recordPurchase(date: DateTime(2026, 10, 1), lines: [PurchaseLine(id, 5, 750)]);
    await expectRule(() => svc.setProductActive(id, false), RuleCode.stillInStock);

    final empty = await svc.addProduct(name: 'Old', categoryId: cat, price: 1);
    await svc.setProductActive(empty, false);
    expect((await svc.productRows()).firstWhere((r) => r.id == empty).active, false);
    await svc.setProductActive(empty, true);
    expect((await svc.productRows()).firstWhere((r) => r.id == empty).active, true);
  });

  test('a category or size used by active products cannot be hidden', () async {
    final cat = await svc.addCategory('Drinks');
    final can = await svc.addSize('Can');
    final id = await svc.addProduct(name: 'Coke', categoryId: cat, sizeId: can, price: 1200);
    await expectRule(() => svc.setCategoryActive(cat, false), RuleCode.inUse);
    await expectRule(() => svc.setSizeActive(can, false), RuleCode.inUse);
    expect((await svc.categoryRows()).single.products, 1);

    await svc.setProductActive(id, false);
    await svc.setCategoryActive(cat, false);
    await svc.setSizeActive(can, false);
    expect((await svc.categoryRows()).single.active, false);
  });

  test('delete: only items with no history can be removed', () async {
    final cat = await svc.addCategory('Drinks');
    final can = await svc.addSize('Can');
    final fresh = await svc.addProduct(name: 'New', categoryId: cat, sizeId: can, price: 100);
    final used = await svc.addProduct(name: 'Coke', categoryId: cat, sizeId: can, price: 1200);
    await InventoryService(db).recordPurchase(
        date: DateTime(2026, 10, 1), lines: [PurchaseLine(used, 3, 700)]);

    // used product, and category / size that still have products
    await expectRule(() => svc.deleteProduct(used), RuleCode.hasHistory);
    await expectRule(() => svc.deleteCategory(cat), RuleCode.hasProducts);
    await expectRule(() => svc.deleteSize(can), RuleCode.hasProducts);

    // a product with no history goes
    await svc.deleteProduct(fresh);
    expect((await svc.productRows()).map((r) => r.id), [used]);
    await expectRule(() => svc.deleteProduct(fresh), RuleCode.recordNotFound);

    // a hidden product still blocks its category
    await expectRule(() => svc.deleteCategory(cat), RuleCode.hasProducts);

    // empty category and size can be deleted
    final emptyCat = await svc.addCategory('Empty');
    final emptySize = await svc.addSize('Tiny');
    await svc.deleteCategory(emptyCat);
    await svc.deleteSize(emptySize);
    expect((await svc.categoryRows()).map((r) => r.name), ['Drinks']);
    expect((await svc.sizeRows()).map((r) => r.name), ['Can']);
  });

  test('PIN can be removed only with the right PIN', () async {
    final pin = PinService(db);
    await pin.setPin('1234');
    await expectRule(() => pin.removePin('0000'), RuleCode.wrongPin);
    await pin.removePin('1234');
    expect(await pin.hasPin(), false);
  });
}