import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:bar_inventory/core/kitchen/qty.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late KitchenService svc;
  late KitchenRepo repo;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    svc = KitchenService(db);
    repo = KitchenRepo(db);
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

  // 1 ပိဿာ = 100 ကျပ်သား
  Future<int> cabbage() => svc.addItem(
      name: 'Cabbage', kind: 'wet', buyUnit: 'ပိဿာ', useUnit: 'ကျပ်သား', factorMilli: 100000);

  test('quantities parse and print as thousandths', () {
    expect(parseMilli('12'), 12000);
    expect(parseMilli('2.5'), 2500);
    expect(parseMilli('0.125'), 125);
    expect(parseMilli('1,200.5'), 1200500);
    expect(parseMilli(''), isNull);
    expect(parseMilli('abc'), isNull);
    expect(parseMilli('1.2345'), isNull);
    expect(fmtMilli(2500), '2.5');
    expect(fmtMilli(2000), '2');
    expect(fmtMilli(1234500), '1,234.5');
    expect(fmtMilli(-250), '-0.25');
    expect(editMilli(1234500), '1234.5');
    expect(toUseMilli(2500, 100000), 250000); // 2.5 viss -> 250 tical
    expect(lineTotal(2500, 2000), 5000); // 2.5 x 2000
  });

  test('items: units are required, duplicates refused, same unit forces factor 1', () async {
    await expectRule(
        () => svc.addItem(name: '', kind: 'dry', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000),
        RuleCode.nameRequired);
    await expectRule(
        () => svc.addItem(name: 'Rice', kind: 'dry', buyUnit: '', useUnit: 'kg', factorMilli: 1000),
        RuleCode.unitRequired);
    await expectRule(
        () => svc.addItem(name: 'Rice', kind: 'dry', buyUnit: 'bag', useUnit: 'kg', factorMilli: 0),
        RuleCode.invalidQuantity);

    final id = await svc.addItem(
        name: 'Sticks', kind: 'dry', buyUnit: 'Stick', useUnit: 'stick', factorMilli: 999);
    final item = (await svc.items()).single;
    expect(item.id, id);
    expect(item.factorMilli, 1000); // same unit: no conversion
    await expectRule(
        () => svc.addItem(name: ' sticks ', kind: 'dry', buyUnit: 'x', useUnit: 'x', factorMilli: 1000),
        RuleCode.duplicateName);
  });

  test('a purchase is converted into the stock unit and valued at the buying price', () async {
    final id = await cabbage();
    final sup = await db.insert('suppliers', {'supplier_name': 'Market'});
    await svc.recordPurchase(
        date: DateTime(2026, 10, 2),
        lines: [KPurchaseLine(id, 2500, 2000)], // 2.5 viss at 2000 Ks per viss
        supplierId: sup);

    expect(await svc.stock(id, KLoc.wh), 250000); // 250 tical
    final stock = (await repo.stockRows()).single;
    expect(stock.whMilli, 250000);
    expect(stock.value, 5000);

    final p = (await repo.purchases()).single;
    expect(p.total, 5000);
    expect(p.supplier, 'Market');
    expect(p.items.single.buyQtyMilli, 2500);
    expect(p.items.single.unit, 'ပိဿာ');
    expect(await repo.lastPrice(id), 2000);
    expect(await repo.lastPrice(999), 0);
    expect(await repo.purchaseTotal('2026-10-01', '2026-10-31'), 5000);
    expect(await repo.purchaseTotal('2026-11-01', '2026-11-30'), 0);
  });

  test('purchase rules', () async {
    final id = await cabbage();
    await expectRule(() => svc.recordPurchase(date: DateTime(2026, 10, 2), lines: []), RuleCode.noItems);
    await expectRule(
        () => svc.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(id, 0, 10)]),
        RuleCode.invalidQuantity);
    await expectRule(
        () => svc.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(id, 1000, -1)]),
        RuleCode.invalidPrice);
    await expectRule(
        () => svc.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(999, 1000, 1)]),
        RuleCode.productNotFound);
    expect(await repo.purchases(), isEmpty); // nothing half-saved
  });

  test('void takes the stock back out; delete needs a void first', () async {
    final id = await cabbage();
    final pid = await svc.recordPurchase(
        date: DateTime(2026, 10, 2), lines: [KPurchaseLine(id, 1000, 2000)]);
    await expectRule(() => svc.deleteVoidedPurchase(pid), RuleCode.notVoided);

    await svc.voidPurchase(pid);
    expect(await svc.stock(id, KLoc.wh), 0);
    expect((await repo.purchases()).single.voided, true);
    await expectRule(() => svc.voidPurchase(pid), RuleCode.alreadyVoided);

    await svc.deleteVoidedPurchase(pid);
    expect(await repo.purchases(), isEmpty);
    await svc.deleteItem(id); // no history left, so the item can go too
    expect(await svc.items(), isEmpty);
  });

  test('void is refused when the goods were already used', () async {
    final id = await cabbage();
    final pid = await svc.recordPurchase(
        date: DateTime(2026, 10, 2), lines: [KPurchaseLine(id, 1000, 2000)]); // 100 tical
    // 30 tical used (a later step will do this through sales; here it is written directly)
    await db.insert('k_ledger', {
      'item_id': id,
      'location': 'wh',
      'qty_milli': -30000,
      'event_type': 'employee_use',
      'event_date': '2026-10-03 10:00:00',
      'event_day': '2026-10-03',
    });
    await expectRule(() => svc.voidPurchase(pid), RuleCode.wouldGoNegative);
    expect(await svc.stock(id, KLoc.wh), 70000); // unchanged
  });

  test('hide and delete items', () async {
    final id = await cabbage();
    await svc.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(id, 1000, 2000)]);
    await expectRule(() => svc.setItemActive(id, false), RuleCode.stillInStock);
    await expectRule(() => svc.deleteItem(id), RuleCode.hasHistory);

    final spare = await svc.addItem(
        name: 'Salt', kind: 'dry', buyUnit: 'packet', useUnit: 'packet', factorMilli: 1000);
    await svc.setItemActive(spare, false);
    expect((await svc.items()).firstWhere((i) => i.id == spare).active, false);
    // hidden and empty items are not in the stock list
    expect((await repo.stockRows()).map((r) => r.item.name), ['Cabbage']);
    await svc.deleteItem(spare);
    await expectRule(() => svc.deleteItem(spare), RuleCode.recordNotFound);
  });

  test('transfer moves goods from WH to a section; undo needs the goods still there', () async {
    final id = await cabbage();
    await svc.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(id, 1000, 2000)]); // 100 tical
    await expectRule(
        () => svc.transfer(date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(id, 150000)]),
        RuleCode.notEnoughStock);
    await expectRule(() => svc.transfer(date: DateTime(2026, 10, 3), to: KLoc.bbq, lines: []), RuleCode.noItems);

    await svc.transfer(
        date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(id, 40000)], note: 'lunch');
    await svc.transfer(date: DateTime(2026, 10, 3), to: KLoc.bbq, lines: [KTransferLine(id, 10000)]);
    expect(await svc.stock(id, KLoc.wh), 50000);
    expect(await svc.stock(id, KLoc.kitchen), 40000);
    expect(await svc.stock(id, KLoc.bbq), 10000);

    final row = (await repo.stockRows()).single;
    expect([row.whMilli, row.kitchenMilli, row.bbqMilli], [50000, 40000, 10000]);

    final list = await repo.transfers();
    expect(list.length, 2);
    final k = list.firstWhere((t) => t.to == KLoc.kitchen);
    expect(k.note, 'lunch');

    // some kitchen stock gets used, so the transfer can no longer be undone
    await db.insert('k_ledger', {
      'item_id': id,
      'location': 'kitchen',
      'qty_milli': -30000,
      'event_type': 'sale_use',
      'event_date': '2026-10-04 10:00:00',
      'event_day': '2026-10-04',
    });
    await expectRule(() => svc.voidTransfer(k.groupId), RuleCode.wouldGoNegative);

    final b = list.firstWhere((t) => t.to == KLoc.bbq);
    await svc.voidTransfer(b.groupId);
    expect(await svc.stock(id, KLoc.wh), 60000);
    expect(await svc.stock(id, KLoc.bbq), 0);
    await expectRule(() => svc.voidTransfer(b.groupId), RuleCode.alreadyVoided);
  });
}