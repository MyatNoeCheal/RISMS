import 'dart:io';

import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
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

  // Cabbage and cooking oil (shared by all), bought into the Main WH and moved to the Kitchen.
  Future<({int cabbage, int oil, int dish})> setup() async {
    final cabbage = await kitchen.addItem(
        name: 'Cabbage', kind: 'wet', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    final oil = await kitchen.addItem(
        name: 'Oil', kind: 'dry', buyUnit: 'bottle', useUnit: 'spoon', factorMilli: 40000, general: true);
    await kitchen.recordPurchase(date: DateTime(2026, 10, 2), lines: [
      KPurchaseLine(cabbage, 10000, 2000), // 10 kg
      KPurchaseLine(oil, 1000, 5000), // 1 bottle = 40 spoons
    ]);
    await kitchen.transfer(date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [
      KTransferLine(cabbage, 10000),
      KTransferLine(oil, 40000),
    ]);
    final dish = await svc.addMenu(name: 'Fried cabbage', section: KLoc.kitchen, price: 3000, packing: 300);
    await svc.setRecipe(dish, [KRecipeLine(cabbage, 1000), KRecipeLine(oil, 2000)]);
    return (cabbage: cabbage, oil: oil, dish: dish);
  }

  test('eat in adds no packing, take away adds the dish packing price per serving', () async {
    final s = await setup();
    final eat = await svc.recordSale(date: DateTime(2026, 10, 4, 12), lines: [KSaleLine(s.dish, 2)]);
    final take = await svc.recordSale(
        date: DateTime(2026, 10, 4, 13), lines: [KSaleLine(s.dish, 3)], takeAway: true);
    final sales = {for (final r in await repo.sales()) r.id: r};
    expect(sales[eat]!.takeAway, false);
    expect(sales[eat]!.total, 6000);
    expect(sales[eat]!.serviceCharge, 0);
    expect(sales[take]!.takeAway, true);
    expect(sales[take]!.serviceCharge, 900); // 3 x 300
    expect(sales[take]!.total, 3 * (3000 + 300));
    expect(await repo.salesTotal('2026-10-04', '2026-10-04'), 6000 + 9900);
    expect(await repo.salesTotal('2026-10-04', '2026-10-04', section: KLoc.kitchen), 6000 + 9900);
  });

  test('the packing charge is kept per sale: a new packing price does not change old bills', () async {
    final s = await setup();
    final id = await svc.recordSale(
        date: DateTime(2026, 10, 4), lines: [KSaleLine(s.dish, 1)], takeAway: true);
    await svc.updateMenu(id: s.dish, name: 'Fried cabbage', section: KLoc.kitchen, price: 3500, packing: 1000);
    final old = (await repo.sales()).firstWhere((r) => r.id == id);
    expect(old.serviceCharge, 300);
    expect(old.total, 3300);
    final next = await svc.recordSale(
        date: DateTime(2026, 10, 5), lines: [KSaleLine(s.dish, 1)], takeAway: true);
    expect((await repo.sales()).firstWhere((r) => r.id == next).total, 4500);
  });

  test('packing price cannot be negative', () async {
    try {
      await svc.addMenu(name: 'X', section: KLoc.kitchen, price: 1000, packing: -1);
      fail('expected invalidPrice');
    } on RuleException catch (e) {
      expect(e.code, RuleCode.invalidPrice);
    }
  });

  test('a shared item can be transferred and is used up from the department it was moved to', () async {
    final s = await setup();
    await svc.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(s.dish, 5)]);
    expect(await kitchen.stock(s.oil, KLoc.kitchen), 40000 - 10000); // 5 x 2 spoons
    expect(await kitchen.stock(s.oil, KLoc.wh), 0);
    expect(await kitchen.stock(s.cabbage, KLoc.kitchen), 10000 - 5000);
    final rows = {for (final r in await KitchenRepo(db).stockRows()) r.item.id: r};
    expect(rows[s.oil]!.item.general, true);
    expect(rows[s.cabbage]!.item.general, false);
  });

  test('voiding a sale gives a shared item back to the Kitchen', () async {
    final s = await setup();
    final id = await svc.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(s.dish, 5)]);
    await svc.voidSale(id);
    expect(await kitchen.stock(s.oil, KLoc.kitchen), 40000);
    expect(await kitchen.stock(s.cabbage, KLoc.kitchen), 10000);
  });

  test('a sale is refused when the Kitchen has too little of a shared item', () async {
    final s = await setup();
    try {
      // a dish that uses only the oil: 21 servings x 2 spoons = 42, but the Kitchen has 40
      final oilOnly = await svc.addMenu(name: 'Oil dish', section: KLoc.kitchen, price: 500);
      await svc.setRecipe(oilOnly, [KRecipeLine(s.oil, 2000)]);
      await svc.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(oilOnly, 21)]);
      fail('expected notEnoughStock');
    } on RuleException catch (e) {
      expect(e.code, RuleCode.notEnoughStock);
      expect(e.params['location'], 'kitchen');
    }
    expect(await kitchen.stock(s.oil, KLoc.kitchen), 40000); // nothing was taken
  });

  test('an item can be switched to shared and back', () async {
    final s = await setup();
    await kitchen.updateItem(
        id: s.cabbage, name: 'Cabbage', kind: 'wet', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000, general: true);
    expect((await kitchen.items()).firstWhere((i) => i.id == s.cabbage).general, true);
    await kitchen.updateItem(
        id: s.cabbage, name: 'Cabbage', kind: 'wet', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    expect((await kitchen.items()).firstWhere((i) => i.id == s.cabbage).general, false);
  });

  test('upgrading a version-5 database adds the new columns and keeps the data', () async {
    final dir = await Directory.systemTemp.createTemp('bar_inventory_upgrade');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'old.db');
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 5,
        onCreate: (d, _) async {
          await d.execute('CREATE TABLE k_items (item_id INTEGER PRIMARY KEY, item_name TEXT)');
          await d.execute('CREATE TABLE k_menu (menu_id INTEGER PRIMARY KEY, menu_name TEXT, price INTEGER)');
          await d.execute('CREATE TABLE k_sales (sale_id INTEGER PRIMARY KEY, total_amount INTEGER)');
          await d.execute(
              'CREATE TABLE k_sale_items (sale_item_id INTEGER PRIMARY KEY, sale_id INTEGER, unit_price INTEGER)');
          await d.execute("INSERT INTO k_menu(menu_name, price) VALUES ('Old dish', 1000)");
          await d.execute('INSERT INTO k_sales(total_amount) VALUES (1000)');
        },
      ),
    );
    await old.close();

    final upgraded = await AppDatabase.open(factory: databaseFactoryFfi, path: path);
    addTearDown(upgraded.close);
    Future<Set<Object?>> cols(String t) async =>
        {for (final r in await upgraded.rawQuery('PRAGMA table_info($t)')) r['name']};
    expect(await cols('k_items'), contains('general'));
    expect(await cols('k_menu'), contains('packing_price'));
    expect(await cols('k_sales'), contains('order_type'));
    expect(await cols('k_sale_items'), contains('packing_price'));
    final dish = (await upgraded.query('k_menu')).first;
    expect(dish['menu_name'], 'Old dish');
    expect(dish['packing_price'], 0);
    expect((await upgraded.query('k_sales')).first['order_type'], 'eat');
  });

  test('upgrading a version-6 database lets the ledger hold Staff stock and keeps its rows', () async {
    final dir = await Directory.systemTemp.createTemp('bar_inventory_upgrade7');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'v6.db');
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 6,
        onCreate: (d, _) async {
          await d.execute('CREATE TABLE k_items (item_id INTEGER PRIMARY KEY, item_name TEXT)');
          await d.execute('''
            CREATE TABLE k_ledger (
              ledger_id  INTEGER PRIMARY KEY AUTOINCREMENT,
              item_id    INTEGER NOT NULL REFERENCES k_items(item_id),
              location   TEXT NOT NULL CHECK (location IN ('wh','kitchen','bbq')),
              qty_milli  INTEGER NOT NULL,
              event_type TEXT NOT NULL CHECK (event_type IN (
                'purchase','transfer_in','transfer_out','sale_use','employee_use',
                'adjustment','count','count_adjust')),
              event_date TEXT NOT NULL,
              event_day  TEXT NOT NULL,
              ref_id     INTEGER,
              group_id   INTEGER,
              reason     TEXT,
              note       TEXT,
              voided     INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL DEFAULT (datetime('now','localtime'))
            )''');
          await d.execute("INSERT INTO k_items(item_name) VALUES ('Cabbage')");
          await d.execute("INSERT INTO k_ledger(item_id, location, qty_milli, event_type, event_date, event_day) "
              "VALUES (1, 'wh', 5000, 'purchase', '2026-10-01 10:00:00', '2026-10-01')");
        },
      ),
    );
    await old.close();

    final upgraded = await AppDatabase.open(factory: databaseFactoryFfi, path: path);
    addTearDown(upgraded.close);
    expect((await upgraded.query('k_ledger')).single['qty_milli'], 5000);
    await upgraded.execute("INSERT INTO k_ledger(item_id, location, qty_milli, event_type, event_date, event_day) "
        "VALUES (1, 'staff', 1000, 'transfer_in', '2026-10-02 10:00:00', '2026-10-02')");
    expect((await upgraded.query('k_ledger')).length, 2);
  });
}