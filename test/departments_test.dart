import 'dart:io';

import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late KitchenService k;
  late KitchenSalesService sales;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    k = KitchenService(db);
    sales = KitchenSalesService(db);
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

  test('items have a group: wet, dry, juice or vegetable', () async {
    final orange = await k.addItem(
        name: 'Orange', kind: 'juice', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    final cabbage = await k.addItem(
        name: 'Cabbage', kind: 'vegetable', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    final rice = await k.addItem(
        name: 'Rice', kind: 'dry', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    final odd = await k.addItem(
        name: 'Odd', kind: 'nonsense', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    final items = {for (final i in await k.items()) i.id: i};
    expect([items[orange]!.group, items[orange]!.kind], ['juice', 'wet']);
    expect([items[cabbage]!.group, items[cabbage]!.kind], ['vegetable', 'wet']);
    expect([items[rice]!.group, items[rice]!.kind], ['dry', 'dry']);
    expect(items[odd]!.group, 'wet');

    await k.updateItem(
        id: orange, name: 'Orange', kind: 'dry', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    final after = (await k.items()).firstWhere((i) => i.id == orange);
    expect([after.group, after.kind], ['dry', 'dry']);
  });

  test('the Main WH moves items to Juice and Pounded, and each sells from its own stock', () async {
    final orange = await k.addItem(
        name: 'Orange', kind: 'juice', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    final ginger = await k.addItem(
        name: 'Ginger', kind: 'vegetable', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    await k.recordPurchase(date: DateTime(2026, 10, 1), lines: [
      KPurchaseLine(orange, 20000, 2500),
      KPurchaseLine(ginger, 5000, 4000),
    ]);
    await k.transfer(date: DateTime(2026, 10, 2), to: KLoc.juice, lines: [KTransferLine(orange, 8000)]);
    await k.transfer(date: DateTime(2026, 10, 2), to: KLoc.pounded, lines: [KTransferLine(ginger, 2000)]);

    final juice = await sales.addMenu(name: 'Orange juice', section: KLoc.juice, price: 1500, packing: 200);
    await sales.setRecipe(juice, [KRecipeLine(orange, 250)]);
    final pounded = await sales.addMenu(name: 'Pounded ginger', section: KLoc.pounded, price: 2000);
    await sales.setRecipe(pounded, [KRecipeLine(ginger, 50)]);

    await sales.recordSale(date: DateTime(2026, 10, 3), lines: [KSaleLine(juice, 4)], takeAway: true);
    await sales.recordSale(date: DateTime(2026, 10, 3), lines: [KSaleLine(pounded, 10)]);
    expect(await k.stock(orange, KLoc.juice), 8000 - 1000);
    expect(await k.stock(ginger, KLoc.pounded), 2000 - 500);
    expect(await k.stock(orange, KLoc.wh), 12000);

    final rows = {for (final r in await KitchenRepo(db).stockRows()) r.item.name: r};
    expect(rows['Orange']!.milliAt(KLoc.juice), 7000);
    expect(rows['Ginger']!.milliAt(KLoc.pounded), 1500);
    expect(rows['Ginger']!.milliAt(KLoc.juice), 0);

    // Juice cannot sell what only Pounded has
    await expectRule(
        () => sales.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(juice, 40)]),
        RuleCode.notEnoughStock);
    // the Staff and the WH are places, not departments with a menu
    await expectRule(() => sales.addMenu(name: 'X', section: KLoc.staff, price: 1), RuleCode.invalidQuantity);
    await expectRule(() => sales.addMenu(name: 'Y', section: KLoc.wh, price: 1), RuleCode.invalidQuantity);
  });

  test('an older database is rebuilt to accept Juice and Pounded without losing menu or recipes', () async {
    final dir = await Directory.systemTemp.createTemp('bar_inventory_upgrade8');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'v7.db');
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 7,
        onCreate: (d, _) async {
          await d.execute('CREATE TABLE k_items (item_id INTEGER PRIMARY KEY AUTOINCREMENT, item_name TEXT)');
          await d.execute('''
            CREATE TABLE k_menu (
              menu_id   INTEGER PRIMARY KEY AUTOINCREMENT,
              menu_name TEXT NOT NULL,
              section   TEXT NOT NULL DEFAULT 'kitchen' CHECK (section IN ('kitchen','bbq')),
              price     INTEGER NOT NULL DEFAULT 0,
              packing_price INTEGER NOT NULL DEFAULT 0,
              is_active INTEGER NOT NULL DEFAULT 1
            )''');
          await d.execute('''
            CREATE TABLE k_recipe (
              recipe_id INTEGER PRIMARY KEY AUTOINCREMENT,
              menu_id   INTEGER NOT NULL REFERENCES k_menu(menu_id) ON DELETE CASCADE,
              item_id   INTEGER NOT NULL REFERENCES k_items(item_id),
              qty_milli INTEGER NOT NULL
            )''');
          await d.execute('''
            CREATE TABLE k_ledger (
              ledger_id  INTEGER PRIMARY KEY AUTOINCREMENT,
              item_id    INTEGER NOT NULL REFERENCES k_items(item_id),
              location   TEXT NOT NULL CHECK (location IN ('wh','kitchen','bbq','staff')),
              qty_milli  INTEGER NOT NULL,
              event_type TEXT NOT NULL,
              event_date TEXT NOT NULL,
              event_day  TEXT NOT NULL,
              ref_id     INTEGER,
              group_id   INTEGER,
              reason     TEXT,
              note       TEXT,
              voided     INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL DEFAULT (datetime('now','localtime'))
            )''');
          await d.execute("INSERT INTO k_items(item_name) VALUES ('Rice')");
          await d.execute("INSERT INTO k_menu(menu_name, section, price) VALUES ('Fried rice', 'kitchen', 4000)");
          await d.execute('INSERT INTO k_recipe(menu_id, item_id, qty_milli) VALUES (1, 1, 300)');
          await d.execute("INSERT INTO k_ledger(item_id, location, qty_milli, event_type, event_date, event_day) "
              "VALUES (1, 'wh', 5000, 'purchase', '2026-10-01 10:00:00', '2026-10-01')");
        },
      ),
    );
    await old.close();

    final upgraded = await AppDatabase.open(factory: databaseFactoryFfi, path: path);
    addTearDown(upgraded.close);
    // nothing was lost or cascaded away
    expect((await upgraded.query('k_menu')).single['menu_name'], 'Fried rice');
    expect((await upgraded.query('k_recipe')).single['qty_milli'], 300);
    expect((await upgraded.query('k_ledger')).single['qty_milli'], 5000);
    expect(await upgraded.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    // and the new places are accepted
    await upgraded.execute("INSERT INTO k_menu(menu_name, section, price) VALUES ('Orange juice', 'juice', 1500)");
    await upgraded.execute("INSERT INTO k_ledger(item_id, location, qty_milli, event_type, event_date, event_day) "
        "VALUES (1, 'pounded', 100, 'transfer_in', '2026-10-02 10:00:00', '2026-10-02')");
    // the item groups column exists
    await upgraded.execute("UPDATE k_items SET grp = 'vegetable'");
    // a second open changes nothing (already current)
    await upgraded.close();
    final again = await AppDatabase.open(factory: databaseFactoryFfi, path: path);
    addTearDown(again.close);
    expect((await again.query('k_menu')).length, 2);
    expect((await again.query('k_recipe')).length, 1);
  });
}