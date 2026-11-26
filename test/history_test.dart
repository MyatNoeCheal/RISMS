import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/ledger/ledger.dart';
import 'package:bar_inventory/core/repo/history_repo.dart';
import 'package:bar_inventory/core/services/catalog_service.dart';
import 'package:bar_inventory/core/services/inventory_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late InventoryService inv;
  late CatalogService cat;
  late int pid;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    inv = InventoryService(db);
    cat = CatalogService(db);
    final c = await cat.addCategory('Beer');
    pid = await cat.addProduct(name: 'Tiger', categoryId: c, price: 3500);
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

  test('history lists sales and purchases newest first, with items', () async {
    final sup = await cat.addSupplier('ABC');
    await inv.recordPurchase(
        date: DateTime(2026, 10, 1), lines: [PurchaseLine(pid, 10, 2100)], supplierId: sup);
    await inv.transfer(date: DateTime(2026, 10, 1), lines: [TransferLine(pid, 6)]);
    await inv.recordSale(date: DateTime(2026, 10, 2), lines: [SaleLine(pid, 2, 3500)]);
    await inv.recordSale(date: DateTime(2026, 10, 3), lines: [SaleLine(pid, 1, 3500)]);

    final repo = HistoryRepo(db);
    final sales = await repo.sales();
    expect(sales.map((s) => s.total), [3500, 7000]); // newest first
    expect(sales.last.items.single.quantity, 2);
    final purchases = await repo.purchases();
    expect(purchases.single.detail, 'ABC');
    expect(purchases.single.items.single.label, 'Tiger');
  });

  test('a sale must be voided before it can be deleted; delete removes everything', () async {
    await inv.recordPurchase(date: DateTime(2026, 10, 1), lines: [PurchaseLine(pid, 10, 2100)]);
    await inv.transfer(date: DateTime(2026, 10, 1), lines: [TransferLine(pid, 6)]);
    final id = await inv.recordSale(date: DateTime(2026, 10, 2), lines: [SaleLine(pid, 2, 3500)]);

    await expectRule(() => inv.deleteVoidedSale(id), RuleCode.notVoided);
    await inv.voidSale(id);
    expect(await Ledger.stock(db, pid, Loc.sale), 6); // items are back in stock
    await inv.deleteVoidedSale(id);

    expect(await HistoryRepo(db).sales(), isEmpty);
    expect(await Ledger.stock(db, pid, Loc.sale), 6); // stock unchanged by the delete
    expect(await db.query('sale_items'), isEmpty);
    await expectRule(() => inv.deleteVoidedSale(id), RuleCode.recordNotFound);
  });

  test('a purchase can be voided then deleted; the supplier can then be deleted', () async {
    final sup = await cat.addSupplier('ABC');
    final id = await inv.recordPurchase(
        date: DateTime(2026, 10, 1), lines: [PurchaseLine(pid, 10, 2100)], supplierId: sup);

    await expectRule(() => cat.deleteSupplier(sup), RuleCode.hasHistory);
    await expectRule(() => inv.deleteVoidedPurchase(id), RuleCode.notVoided);
    await inv.voidPurchase(id);
    expect(await Ledger.stock(db, pid, Loc.wh), 0);
    await expectRule(() => cat.deleteSupplier(sup), RuleCode.hasHistory); // voided still counts
    await inv.deleteVoidedPurchase(id);
    await cat.deleteSupplier(sup);
    expect(await cat.supplierRows(), isEmpty);
  });

  test('supplier add, duplicate, rename and hide', () async {
    final a = await cat.addSupplier('Golden');
    await expectRule(() => cat.addSupplier(' golden '), RuleCode.duplicateName);
    await cat.renameSupplier(a, 'Golden Co');
    await cat.setSupplierActive(a, false);
    final row = (await cat.supplierRows()).single;
    expect((row.name, row.active, row.products), ('Golden Co', false, 0));
  });
}