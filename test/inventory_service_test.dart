import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/ledger/ledger.dart';
import 'package:bar_inventory/core/services/inventory_service.dart';
import 'package:bar_inventory/core/services/pin_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late InventoryService svc;
  late int coke, chivas, supplier;

  // Fixed "days" so tests do not depend on today's date.
  DateTime d(int day, [int hour = 10]) => DateTime(2026, 10, day, hour);

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    svc = InventoryService(db);
    final cat = await db.insert('categories', {'category_name': 'Drinks'});
    final can = await db.insert('size_types', {'code': 'C', 'name': 'Can'});
    final liter = await db.insert('size_types', {'code': '1L', 'name': '1 Liter'});
    coke = await db.insert('products', {'product_name': 'Coke', 'category_id': cat, 'size_type_id': can});
    chivas = await db.insert('products', {'product_name': 'Chivas', 'category_id': cat, 'size_type_id': liter});
    supplier = await db.insert('suppliers', {'supplier_name': 'Golden'});
  });

  tearDown(() => db.close());

  Future<int> wh(int p) => Ledger.stock(db, p, Loc.wh);
  Future<int> sale(int p) => Ledger.stock(db, p, Loc.sale);

  Future<void> expectRule(Future<void> Function() f, RuleCode code) async {
    try {
      await f();
    } on RuleException catch (e) {
      expect(e.code, code);
      return;
    }
    fail('expected RuleException($code)');
  }

  /// 24 Coke into WH on day 1, 12 moved to Sale.
  Future<void> stockUp() async {
    await svc.recordPurchase(
        date: d(1), supplierId: supplier, lines: [PurchaseLine(coke, 24, 750)]);
    await svc.transfer(date: d(1, 11), lines: [TransferLine(coke, 12)]);
  }

  group('stock ledger', () {
    test('purchase adds to WH; transfer moves WH to Sale', () async {
      await stockUp();
      expect(await wh(coke), 12);
      expect(await sale(coke), 12);
    });

    test('stock is the sum of ledger rows', () async {
      await stockUp();
      final r = await db.rawQuery(
          "SELECT SUM(qty_change) s FROM stock_ledger WHERE product_id = ? AND voided = 0", [coke]);
      expect(r.first['s'], 24); // 24 in, transfer nets to zero overall
    });
  });

  group('sales', () {
    test('sale reduces Sale stock and stores the latest purchase cost', () async {
      await stockUp();
      final id = await svc.recordSale(date: d(2), lines: [SaleLine(coke, 5, 1200)]);
      expect(await sale(coke), 7);
      final item = (await db.query('sale_items', where: 'sale_id = ?', whereArgs: [id])).first;
      expect(item['unit_cost'], 750);
    });

    test('cannot sell more than Sale stock (WH stock does not count)', () async {
      await stockUp();
      await expectRule(
          () => svc.recordSale(date: d(2), lines: [SaleLine(coke, 13, 1200)]), RuleCode.notEnoughStock);
    });

    test('same product on two rows is checked as one total', () async {
      await stockUp();
      await expectRule(
          () => svc.recordSale(
              date: d(2), lines: [SaleLine(coke, 7, 1200), SaleLine(coke, 7, 1200)]),
          RuleCode.notEnoughStock);
      expect(await sale(coke), 12); // nothing was saved
    });

    test('voiding a sale puts the items back', () async {
      await stockUp();
      final id = await svc.recordSale(date: d(2), lines: [SaleLine(coke, 5, 1200)]);
      final r = await svc.voidSale(id);
      expect(r.onCountedDay, false);
      expect(await sale(coke), 12);
      await expectRule(() => svc.voidSale(id), RuleCode.alreadyVoided);
    });

    test('cost follows the most recent completed purchase', () async {
      await stockUp();
      await svc.recordPurchase(date: d(2), lines: [PurchaseLine(coke, 6, 800)]);
      await svc.transfer(date: d(2, 11), lines: [TransferLine(coke, 6)]);
      final id = await svc.recordSale(date: d(3), lines: [SaleLine(coke, 1, 1200)]);
      final item = (await db.query('sale_items', where: 'sale_id = ?', whereArgs: [id])).first;
      expect(item['unit_cost'], 800);
    });
  });

  group('transfers', () {
    test('cannot move more than WH has', () async {
      await svc.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 5, 750)]);
      await expectRule(
          () => svc.transfer(date: d(1, 11), lines: [TransferLine(coke, 6)]), RuleCode.notEnoughStock);
    });

    test('deleting a transfer returns units to WH, refused if Sale already sold them', () async {
      await stockUp();
      final g = (await db.query('stock_ledger',
              where: "event_type = 'transfer_out'", columns: ['group_id']))
          .first['group_id'] as int;
      await svc.recordSale(date: d(2), lines: [SaleLine(coke, 10, 1200)]);
      await expectRule(() => svc.deleteTransfer(g), RuleCode.wouldGoNegative);
    });

    test('deleting an unused transfer works', () async {
      await stockUp();
      final g = (await db.query('stock_ledger',
              where: "event_type = 'transfer_out'", columns: ['group_id']))
          .first['group_id'] as int;
      await svc.deleteTransfer(g);
      expect(await wh(coke), 24);
      expect(await sale(coke), 0);
    });
  });

  group('purchases', () {
    test('void removes WH stock, refused if it would go negative', () async {
      await svc.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      final id = await svc.recordPurchase(date: d(1, 12), lines: [PurchaseLine(coke, 10, 750)]);
      await svc.transfer(date: d(1, 13), lines: [TransferLine(coke, 15)]);
      await expectRule(() => svc.voidPurchase(id), RuleCode.wouldGoNegative);
    });

    test('void works when stock allows it', () async {
      final id = await svc.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      await svc.voidPurchase(id);
      expect(await wh(coke), 0);
    });
  });

  group('FOC and adjustments', () {
    test('FOC received adds to WH; FOC given needs Sale stock', () async {
      await svc.recordFoc(productId: coke, quantity: 6, received: true, date: d(1));
      expect(await wh(coke), 6);
      await expectRule(
          () => svc.recordFoc(productId: coke, quantity: 1, received: false, date: d(1, 12)),
          RuleCode.notEnoughStock);
    });

    test('damaged removes, found adds, correction needs a reason', () async {
      await stockUp();
      await svc.recordAdjustment(
          productId: coke, quantity: 2, kind: 'damaged', location: Loc.sale, date: d(2));
      expect(await sale(coke), 10);
      await svc.recordAdjustment(
          productId: coke, quantity: 1, kind: 'found', location: Loc.sale, date: d(2, 12));
      expect(await sale(coke), 11);
      await expectRule(
          () => svc.recordAdjustment(
              productId: coke, quantity: 1, kind: 'correction', location: Loc.sale, date: d(2, 13)),
          RuleCode.reasonRequired);
    });

    test('adjustment cannot make stock negative', () async {
      await stockUp();
      await expectRule(
          () => svc.recordAdjustment(
              productId: coke, quantity: 13, kind: 'lost', location: Loc.sale, date: d(2)),
          RuleCode.notEnoughStock);
    });
  });

  group('daily count', () {
    test('expected = opening + movements; difference becomes a ledger row', () async {
      await stockUp();
      await svc.recordSale(date: d(2), lines: [SaleLine(coke, 5, 1200)]);
      final sheet = await svc.countSheet('2026-10-02', Loc.sale);
      final row = sheet.firstWhere((r) => r.productId == coke);
      expect(row.figures.opening, 12);
      expect(row.figures.expected, 7);

      final res = await svc.saveCount(day: '2026-10-02', location: Loc.sale, physical: {coke: 6});
      expect(res.withDifference, 1);
      expect(await sale(coke), 6); // the count is now the truth
    });

    test('a counted day is closed for new movements, but later days work', () async {
      await stockUp();
      await svc.saveCount(day: '2026-10-02', location: Loc.sale, physical: {coke: 12});
      await expectRule(
          () => svc.recordSale(date: d(2, 20), lines: [SaleLine(coke, 1, 1200)]),
          RuleCode.dayClosed);
      await svc.recordSale(date: d(3), lines: [SaleLine(coke, 1, 1200)]);
      expect(await sale(coke), 11);
    });

    test('the next day opens from the previous count, not from the records', () async {
      await stockUp();
      await svc.saveCount(day: '2026-10-02', location: Loc.sale, physical: {coke: 10});
      final row = (await svc.countSheet('2026-10-03', Loc.sale)).firstWhere((r) => r.productId == coke);
      expect(row.figures.opening, 10);
    });

    test('recounting the same day replaces the earlier count', () async {
      await stockUp();
      await svc.saveCount(day: '2026-10-02', location: Loc.sale, physical: {coke: 10});
      await svc.saveCount(day: '2026-10-02', location: Loc.sale, physical: {coke: 11});
      expect(await sale(coke), 11);
      final n = await db.rawQuery('SELECT COUNT(*) c FROM daily_counts');
      expect(n.first['c'], 1);
    });

    test('cannot count an earlier day after a later one', () async {
      await stockUp();
      await svc.saveCount(day: '2026-10-03', location: Loc.sale, physical: {coke: 12});
      await expectRule(
          () => svc.saveCount(day: '2026-10-02', location: Loc.sale, physical: {coke: 12}),
          RuleCode.dayClosed);
    });

    test('WH and Sale are counted separately', () async {
      await stockUp();
      await svc.saveCount(day: '2026-10-02', location: Loc.sale, physical: {coke: 12});
      // WH was not counted, so purchases to WH on that day are still allowed
      await svc.recordPurchase(date: d(2), lines: [PurchaseLine(coke, 6, 750)]);
      expect(await wh(coke), 18);
    });

    test('voiding a sale from a counted day keeps stock, reports are corrected, count goes stale',
        () async {
      await stockUp();
      final id = await svc.recordSale(date: d(2), lines: [SaleLine(coke, 5, 1200)]);
      await svc.saveCount(day: '2026-10-02', location: Loc.sale, physical: {coke: 7});

      final r = await svc.voidSale(id);
      expect(r.onCountedDay, true);
      expect(await sale(coke), 7); // unchanged: the count is the truth

      final row = (await svc.countSheet('2026-10-02', Loc.sale)).firstWhere((r) => r.productId == coke);
      expect(row.figures.expected, 12); // the sale no longer counts
      expect(row.stale, true); // saved count was made when expected was 7

      // saving again refreshes it, and stock stays at what was physically counted
      await svc.saveCount(day: '2026-10-02', location: Loc.sale, physical: {coke: 7});
      expect(await sale(coke), 7);
      final fresh = (await svc.countSheet('2026-10-02', Loc.sale)).firstWhere((r) => r.productId == coke);
      expect(fresh.stale, false);
    });

    test('a purchase on a counted day can no longer be voided', () async {
      final id = await svc.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      await svc.saveCount(day: '2026-10-01', location: Loc.wh, physical: {coke: 10});
      await expectRule(() => svc.voidPurchase(id), RuleCode.dayClosed);
    });
  });

  group('validation', () {
    test('quantity and price rules', () async {
      await expectRule(
          () => svc.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 0, 750)]),
          RuleCode.invalidQuantity);
      await expectRule(
          () => svc.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 1, -1)]),
          RuleCode.invalidPrice);
      await expectRule(() => svc.recordSale(date: d(1), lines: []), RuleCode.noItems);
    });

    test('failed operations save nothing', () async {
      await stockUp();
      await expectRule(
          () => svc.recordSale(
              date: d(2), lines: [SaleLine(coke, 1, 1200), SaleLine(chivas, 1, 90000)]),
          RuleCode.notEnoughStock);
      expect((await db.query('sales')).length, 0);
      expect(await sale(coke), 12);
    });
  });

  group('PIN', () {
    test('set, verify, change', () async {
      final pin = PinService(db);
      expect(await pin.hasPin(), false);
      await pin.setPin('1234');
      expect(await pin.verify('1234'), true);
      expect(await pin.verify('0000'), false);
      await expectRule(() => pin.changePin('0000', '5678'), RuleCode.wrongPin);
      await pin.changePin('1234', '5678');
      expect(await pin.verify('5678'), true);
    });

    test('short PIN is rejected', () async {
      await expectRule(() => PinService(db).setPin('12'), RuleCode.pinTooShort);
    });
  });
}
