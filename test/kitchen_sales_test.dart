import 'dart:io';

import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/db/schema.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late KitchenService kitchen;
  late KitchenSalesService svc;
  late KitchenSalesRepo repo;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    kitchen = KitchenService(db);
    svc = KitchenSalesService(db);
    repo = KitchenSalesRepo(db);
  });
  tearDown(() => db.close());

  Future<void> expectRule(Future<void> Function() f, RuleCode code) async {
    try {
      await f();
    } on RuleException catch (e) {
      expect(e.code, code);
      return;
    }
    fail('expected $code');
  }

  // 100 tical of cabbage in the Kitchen, 20 sticks of pork in BBQ.
  Future<({int cabbage, int pork})> stocked() async {
    final cabbage = await kitchen.addItem(
        name: 'Cabbage', kind: 'wet', buyUnit: 'ပိဿာ', useUnit: 'ကျပ်သား', factorMilli: 100000);
    final pork = await kitchen.addItem(
        name: 'Pork stick', kind: 'wet', buyUnit: 'stick', useUnit: 'stick', factorMilli: 1000);
    await kitchen.recordPurchase(date: DateTime(2026, 10, 2), lines: [
      KPurchaseLine(cabbage, 1000, 2000), // 1 viss = 100 tical
      KPurchaseLine(pork, 20000, 300),
    ]);
    await kitchen.transfer(
        date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(cabbage, 100000)]);
    await kitchen.transfer(date: DateTime(2026, 10, 3), to: KLoc.bbq, lines: [KTransferLine(pork, 20000)]);
    return (cabbage: cabbage, pork: pork);
  }

  test('menu rules: name, price, duplicate, hide, delete', () async {
    await expectRule(() => svc.addMenu(name: ' ', section: KLoc.kitchen, price: 1000), RuleCode.nameRequired);
    await expectRule(() => svc.addMenu(name: 'Salad', section: KLoc.kitchen, price: -1), RuleCode.invalidPrice);
    await expectRule(() => svc.addMenu(name: 'Salad', section: KLoc.wh, price: 1000), RuleCode.invalidQuantity);
    final id = await svc.addMenu(name: 'Salad', section: KLoc.kitchen, price: 3000);
    await expectRule(() => svc.addMenu(name: 'salad', section: KLoc.bbq, price: 1), RuleCode.duplicateName);

    await svc.updateMenu(id: id, name: 'Green salad', section: KLoc.kitchen, price: 3500);
    final m = (await svc.menu()).single;
    expect([m.name, m.price, m.section, m.ingredients], ['Green salad', 3500, KLoc.kitchen, 0]);

    await svc.setMenuActive(id, false);
    expect((await svc.menu()).single.active, false);
    await svc.deleteMenu(id);
    expect(await svc.menu(), isEmpty);
    await expectRule(() => svc.deleteMenu(id), RuleCode.recordNotFound);
  });

  test('recipe rules and an item used by a recipe cannot be deleted', () async {
    final s = await stocked();
    final id = await svc.addMenu(name: 'Salad', section: KLoc.kitchen, price: 3000);
    await expectRule(() => svc.setRecipe(id, [KRecipeLine(s.cabbage, 0)]), RuleCode.invalidQuantity);
    await expectRule(
        () => svc.setRecipe(id, [KRecipeLine(s.cabbage, 1000), KRecipeLine(s.cabbage, 2000)]),
        RuleCode.duplicateName);
    await expectRule(() => svc.setRecipe(id, [KRecipeLine(999, 1000)]), RuleCode.productNotFound);

    await svc.setRecipe(id, [KRecipeLine(s.cabbage, 20000)]);
    await svc.setRecipe(id, [KRecipeLine(s.cabbage, 25000)]); // replaces
    expect((await svc.recipe(id)).single.qtyMilli, 25000);
    expect((await svc.menu()).single.ingredients, 1);

    final spare = await kitchen.addItem(
        name: 'Salt', kind: 'dry', buyUnit: 'packet', useUnit: 'packet', factorMilli: 1000);
    await svc.setRecipe(id, [KRecipeLine(spare, 1000)]);
    await expectRule(() => kitchen.deleteItem(spare), RuleCode.inRecipe);
    await svc.setRecipe(id, []);
    await kitchen.deleteItem(spare);
  });

  test('a sale uses up the recipe from the selling section', () async {
    final s = await stocked();
    final salad = await svc.addMenu(name: 'Salad', section: KLoc.kitchen, price: 3000);
    await svc.setRecipe(salad, [KRecipeLine(s.cabbage, 20000)]); // 20 tical a serving
    final bbq = await svc.addMenu(name: 'Pork BBQ', section: KLoc.bbq, price: 500);
    await svc.setRecipe(bbq, [KRecipeLine(s.pork, 1000)]); // 1 stick

    final id = await svc.recordSale(
        date: DateTime(2026, 10, 4),
        lines: [KSaleLine(salad, 3), KSaleLine(bbq, 4)],
        note: 'table 2');
    expect(await kitchen.stock(s.cabbage, KLoc.kitchen), 40000); // 100 - 60
    expect(await kitchen.stock(s.pork, KLoc.bbq), 16000);
    expect(await kitchen.stock(s.cabbage, KLoc.wh), 0);

    final r = (await repo.sales()).single;
    expect(r.id, id);
    expect(r.total, 3 * 3000 + 4 * 500);
    expect(r.note, 'table 2');
    expect(r.items.map((i) => '${i.name}x${i.qty}'), ['Saladx3', 'Pork BBQx4']);
    expect(await repo.salesTotal('2026-10-01', '2026-10-31'), 11000);
    expect(await repo.salesTotal('2026-11-01', '2026-11-30'), 0);
  });

  test('a sale is refused when the section is short, and nothing is half-saved', () async {
    final s = await stocked();
    final salad = await svc.addMenu(name: 'Salad', section: KLoc.kitchen, price: 3000);
    await svc.setRecipe(salad, [KRecipeLine(s.cabbage, 20000)]);
    await expectRule(
        () => svc.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(salad, 6)]),
        RuleCode.notEnoughStock); // needs 120, has 100
    await expectRule(() => svc.recordSale(date: DateTime(2026, 10, 4), lines: []), RuleCode.noItems);
    await expectRule(
        () => svc.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(salad, 0)]),
        RuleCode.invalidQuantity);
    await expectRule(
        () => svc.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(999, 1)]),
        RuleCode.productNotFound);
    expect(await repo.sales(), isEmpty);
    expect(await kitchen.stock(s.cabbage, KLoc.kitchen), 100000);

    // a dish without a recipe can always be sold
    final tea = await svc.addMenu(name: 'Tea', section: KLoc.kitchen, price: 500);
    await svc.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(tea, 2)]);
    expect((await repo.sales()).single.total, 1000);
  });

  test('void gives the ingredients back; delete needs a void; sold dishes are kept', () async {
    final s = await stocked();
    final salad = await svc.addMenu(name: 'Salad', section: KLoc.kitchen, price: 3000);
    await svc.setRecipe(salad, [KRecipeLine(s.cabbage, 20000)]);
    final id = await svc.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(salad, 2)]);

    await expectRule(() => svc.deleteVoidedSale(id), RuleCode.notVoided);
    await expectRule(() => svc.deleteMenu(salad), RuleCode.hasHistory);

    await svc.voidSale(id);
    expect(await kitchen.stock(s.cabbage, KLoc.kitchen), 100000);
    expect((await repo.sales()).single.voided, true);
    expect(await repo.salesTotal('2026-10-01', '2026-10-31'), 0);
    await expectRule(() => svc.voidSale(id), RuleCode.alreadyVoided);

    await svc.deleteVoidedSale(id);
    expect(await repo.sales(), isEmpty);
    expect(await kitchen.stock(s.cabbage, KLoc.kitchen), 100000);
    await svc.deleteMenu(salad); // never sold any more
  });

  test('a database from before the sales tables is upgraded', () async {
    final path = '${Directory.systemTemp.path}/k_upgrade_${DateTime.now().microsecondsSinceEpoch}.db';
    final old = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
            version: 3,
            onCreate: (d, _) async {
              for (final sql in createStatements.where((s) => !kitchenSalesStatements.contains(s) && !kitchenStaffStatements.contains(s))) {
                await d.execute(sql);
              }
            }));
    await old.close();
    final upgraded = await AppDatabase.open(factory: databaseFactoryFfi, path: path);
    final s = KitchenSalesService(upgraded);
    await s.addMenu(name: 'Tea', section: KLoc.kitchen, price: 500);
    expect((await s.menu()).length, 1);
    await upgraded.close();
    await databaseFactoryFfi.deleteDatabase(path);
  });
}