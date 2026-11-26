import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:bar_inventory/core/ledger/ledger.dart';
import 'package:bar_inventory/core/repo/history_repo.dart';
import 'package:bar_inventory/core/services/inventory_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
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

  group('kitchen', () {
    late KitchenService k;
    late KitchenSalesService sales;
    late int rice;

    setUp(() async {
      k = KitchenService(db);
      sales = KitchenSalesService(db);
      rice = await k.addItem(name: 'Rice', kind: 'dry', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    });

    test('edit a purchase: quantity, price and supplier change, the number stays', () async {
      final id = await k.recordPurchase(
          date: DateTime(2026, 10, 2, 9), lines: [KPurchaseLine(rice, 10000, 2000)]);
      await k.updatePurchase(
          purchaseId: id,
          date: DateTime(2026, 10, 2, 9),
          lines: [KPurchaseLine(rice, 12000, 2500)],
          note: 'fixed');
      expect(await k.stock(rice, KLoc.wh), 12000);
      final p = (await KitchenRepo(db).purchases()).single;
      expect([p.id, p.total, p.note, p.items.single.itemId], [id, 30000, 'fixed', rice]);
    });

    test('edit a purchase upward even when part of it was already moved on', () async {
      final id = await k.recordPurchase(
          date: DateTime(2026, 10, 2, 9), lines: [KPurchaseLine(rice, 10000, 2000)]);
      await k.transfer(date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(rice, 8000)]);
      await k.updatePurchase(
          purchaseId: id, date: DateTime(2026, 10, 2, 9), lines: [KPurchaseLine(rice, 12000, 2000)]);
      expect(await k.stock(rice, KLoc.wh), 4000);
    });

    test('edit or delete a purchase is refused when the goods were already used', () async {
      final id = await k.recordPurchase(
          date: DateTime(2026, 10, 2, 9), lines: [KPurchaseLine(rice, 10000, 2000)]);
      await k.transfer(date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(rice, 8000)]);
      await expectRule(
          () => k.updatePurchase(
              purchaseId: id, date: DateTime(2026, 10, 2, 9), lines: [KPurchaseLine(rice, 5000, 2000)]),
          RuleCode.wouldGoNegative);
      await expectRule(() => k.deletePurchase(id), RuleCode.wouldGoNegative);
      // nothing changed
      expect(await k.stock(rice, KLoc.wh), 2000);
      expect((await KitchenRepo(db).purchases()).length, 1);
    });

    test('delete an unused purchase removes it completely', () async {
      final id = await k.recordPurchase(
          date: DateTime(2026, 10, 2, 9), lines: [KPurchaseLine(rice, 10000, 2000)]);
      await k.deletePurchase(id);
      expect(await KitchenRepo(db).purchases(), isEmpty);
      expect(await k.stock(rice, KLoc.wh), 0);
      expect(await db.query('k_ledger'), isEmpty);
      await expectRule(() => k.deletePurchase(id), RuleCode.recordNotFound);
    });

    test('edit a transfer: quantity and destination change, the number stays', () async {
      await k.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(rice, 10000, 2000)]);
      await k.transfer(date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(rice, 3000)]);
      final t = (await KitchenRepo(db).transfers()).single;
      await k.updateTransfer(groupId: t.groupId, to: KLoc.staff, qtyMilli: 5000, note: 'staff');
      expect(await k.stock(rice, KLoc.wh), 5000);
      expect(await k.stock(rice, KLoc.kitchen), 0);
      expect(await k.stock(rice, KLoc.staff), 5000);
      final after = (await KitchenRepo(db).transfers()).single;
      expect([after.groupId, after.to, after.qtyMilli, after.note, after.itemId],
          [t.groupId, KLoc.staff, 5000, 'staff', rice]);
      // too much for the WH
      await expectRule(
          () => k.updateTransfer(groupId: t.groupId, to: KLoc.kitchen, qtyMilli: 10001),
          RuleCode.notEnoughStock);
      expect(await k.stock(rice, KLoc.staff), 5000); // unchanged after the refusal
    });

    test('delete a transfer is refused when the department already used the goods', () async {
      await k.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(rice, 10000, 2000)]);
      await k.transfer(date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(rice, 3000)]);
      final dish = await sales.addMenu(name: 'Rice dish', section: KLoc.kitchen, price: 1000);
      await sales.setRecipe(dish, [KRecipeLine(rice, 1000)]);
      await sales.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(dish, 2)]);
      final t = (await KitchenRepo(db).transfers()).single;
      await expectRule(() => k.deleteTransfer(t.groupId), RuleCode.wouldGoNegative);
      await expectRule(
          () => k.updateTransfer(groupId: t.groupId, to: KLoc.kitchen, qtyMilli: 1000),
          RuleCode.wouldGoNegative);
      expect(await k.stock(rice, KLoc.kitchen), 1000); // nothing changed
    });

    test('delete an unused transfer gives the goods back to the WH', () async {
      await k.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(rice, 10000, 2000)]);
      await k.transfer(date: DateTime(2026, 10, 3), to: KLoc.bbq, lines: [KTransferLine(rice, 3000)]);
      final t = (await KitchenRepo(db).transfers()).single;
      await k.deleteTransfer(t.groupId);
      expect(await k.stock(rice, KLoc.wh), 10000);
      expect(await k.stock(rice, KLoc.bbq), 0);
      expect(await KitchenRepo(db).transfers(), isEmpty);
    });

    Future<({int dish})> sellable() async {
      await k.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(rice, 10000, 2000)]);
      await k.transfer(date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(rice, 10000)]);
      final dish = await sales.addMenu(name: 'Rice dish', section: KLoc.kitchen, price: 1000, packing: 100);
      await sales.setRecipe(dish, [KRecipeLine(rice, 1000)]);
      return (dish: dish);
    }

    test('edit a sale: servings, eat in / take away change, stock follows, number stays', () async {
      final s = await sellable();
      final id = await sales.recordSale(date: DateTime(2026, 10, 4, 12), lines: [KSaleLine(s.dish, 3)]);
      expect(await k.stock(rice, KLoc.kitchen), 7000);
      await sales.updateSale(
          saleId: id,
          date: DateTime(2026, 10, 4, 12),
          lines: [KSaleLine(s.dish, 5)],
          takeAway: true,
          note: 'fixed');
      expect(await k.stock(rice, KLoc.kitchen), 5000);
      final r = (await KitchenSalesRepo(db).sales()).single;
      expect([r.id, r.total, r.takeAway, r.note, r.items.single.menuId],
          [id, 5 * 1100, true, 'fixed', s.dish]);
    });

    test('edit a sale is checked against stock without the old bill; refused if still too much', () async {
      final s = await sellable();
      final id = await sales.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(s.dish, 8)]);
      // 2 left now, but without the old bill there are 10, so 9 is fine
      await sales.updateSale(saleId: id, date: DateTime(2026, 10, 4), lines: [KSaleLine(s.dish, 9)]);
      expect(await k.stock(rice, KLoc.kitchen), 1000);
      await expectRule(
          () => sales.updateSale(saleId: id, date: DateTime(2026, 10, 4), lines: [KSaleLine(s.dish, 11)]),
          RuleCode.notEnoughStock);
      expect(await k.stock(rice, KLoc.kitchen), 1000); // the old bill is still there
      expect((await KitchenSalesRepo(db).sales()).single.items.single.qty, 9);
    });

    test('delete a sale gives the ingredients back and removes the bill', () async {
      final s = await sellable();
      final id = await sales.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(s.dish, 4)]);
      await sales.deleteSale(id);
      expect(await k.stock(rice, KLoc.kitchen), 10000);
      expect(await KitchenSalesRepo(db).sales(), isEmpty);
      expect(await db.query('k_sale_items'), isEmpty);
      await expectRule(() => sales.deleteSale(id), RuleCode.recordNotFound);
    });
  });

  group('bar', () {
    late InventoryService inv;
    late int coke;
    DateTime d(int day, [int hour = 10]) => DateTime(2026, 10, day, hour);
    Future<int> wh() => Ledger.stock(db, coke, Loc.wh);
    Future<int> sale() => Ledger.stock(db, coke, Loc.sale);

    setUp(() async {
      inv = InventoryService(db);
      final cat = await db.insert('categories', {'category_name': 'Drinks'});
      final can = await db.insert('size_types', {'code': 'C', 'name': 'Can'});
      coke = await db.insert('products', {'product_name': 'Coke', 'category_id': cat, 'size_type_id': can});
    });

    test('edit a purchase keeps its number; edit up is allowed after moving some on', () async {
      final id = await inv.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      await inv.transfer(date: d(2), lines: [TransferLine(coke, 8)]);
      await inv.updatePurchase(
          purchaseId: id, date: d(1), lines: [PurchaseLine(coke, 12, 800)], note: 'fixed');
      expect(await wh(), 4);
      final p = (await HistoryRepo(db).purchases()).single;
      expect([p.id, p.total, p.note, p.items.single.productId], [id, 9600, 'fixed', coke]);
      await expectRule(
          () => inv.updatePurchase(purchaseId: id, date: d(1), lines: [PurchaseLine(coke, 5, 800)]),
          RuleCode.wouldGoNegative);
      await expectRule(() => inv.deletePurchase(id), RuleCode.wouldGoNegative);
      expect(await wh(), 4); // unchanged after both refusals
    });

    test('delete a purchase removes it completely', () async {
      final id = await inv.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      await inv.deletePurchase(id);
      expect(await HistoryRepo(db).purchases(), isEmpty);
      expect(await db.query('stock_ledger'), isEmpty);
      expect(await wh(), 0);
    });

    test('a counted day cannot be edited or deleted for purchases', () async {
      final id = await inv.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      await inv.saveCount(day: '2026-10-01', location: Loc.wh, physical: {coke: 10});
      await expectRule(() => inv.deletePurchase(id), RuleCode.dayClosed);
      await expectRule(
          () => inv.updatePurchase(purchaseId: id, date: d(1), lines: [PurchaseLine(coke, 9, 750)]),
          RuleCode.dayClosed);
    });

    test('edit a sale keeps its number and is checked without the old bill', () async {
      await inv.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      await inv.transfer(date: d(1, 11), lines: [TransferLine(coke, 10)]);
      final id = await inv.recordSale(date: d(2), lines: [SaleLine(coke, 8, 1200)]);
      await inv.updateSale(saleId: id, date: d(2), lines: [SaleLine(coke, 10, 1300)], payment: 'Card');
      expect(await sale(), 0);
      final s = (await HistoryRepo(db).sales()).single;
      expect([s.id, s.total, s.detail], [id, 13000, 'Card']);
      await expectRule(
          () => inv.updateSale(saleId: id, date: d(2), lines: [SaleLine(coke, 11, 1300)]),
          RuleCode.notEnoughStock);
      expect(await sale(), 0);
    });

    test('delete a sale puts the goods back and removes the bill', () async {
      await inv.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      await inv.transfer(date: d(1, 11), lines: [TransferLine(coke, 10)]);
      final id = await inv.recordSale(date: d(2), lines: [SaleLine(coke, 4, 1200)]);
      await inv.deleteSale(id);
      expect(await sale(), 10);
      expect(await HistoryRepo(db).sales(), isEmpty);
      expect(await db.query('sale_items'), isEmpty);
      await expectRule(() => inv.deleteSale(id), RuleCode.recordNotFound);
    });

    test('edit and delete a transfer', () async {
      await inv.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      await inv.transfer(date: d(1, 11), lines: [TransferLine(coke, 4)], note: 'a');
      final t = (await HistoryRepo(db).transfers()).single;
      expect([t.quantity, t.note, t.productId], [4, 'a', coke]);

      await inv.updateTransfer(groupId: t.groupId, quantity: 6, note: 'b');
      expect([await wh(), await sale()], [4, 6]);
      final t2 = (await HistoryRepo(db).transfers()).single;
      expect([t2.groupId, t2.quantity, t2.note], [t.groupId, 6, 'b']);
      await expectRule(
          () => inv.updateTransfer(groupId: t.groupId, quantity: 11), RuleCode.notEnoughStock);

      // Sale already sold 5, so the transfer can no longer be cut below that or removed
      await inv.recordSale(date: d(2), lines: [SaleLine(coke, 5, 1200)]);
      await expectRule(
          () => inv.updateTransfer(groupId: t.groupId, quantity: 4), RuleCode.wouldGoNegative);
      await expectRule(() => inv.deleteTransfer(t.groupId), RuleCode.wouldGoNegative);
      expect([await wh(), await sale()], [4, 1]);
    });

    test('delete an unused transfer removes both rows', () async {
      await inv.recordPurchase(date: d(1), lines: [PurchaseLine(coke, 10, 750)]);
      await inv.transfer(date: d(1, 11), lines: [TransferLine(coke, 4)]);
      final t = (await HistoryRepo(db).transfers()).single;
      await inv.deleteTransfer(t.groupId);
      expect([await wh(), await sale()], [10, 0]);
      expect(await HistoryRepo(db).transfers(), isEmpty);
      expect((await db.query('stock_ledger', where: "event_type LIKE 'transfer%'")), isEmpty);
    });
  });
}