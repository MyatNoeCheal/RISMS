import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_report_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:bar_inventory/core/reports/report_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Database db;
  const oct = DateRange('2026-10-01', '2026-10-31');

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
  });
  tearDown(() => db.close());

  test('BBQ views see only BBQ dishes, sales, stock and totals', () async {
    final k = KitchenService(db);
    final s = KitchenSalesService(db);
    final repo = KitchenSalesRepo(db);
    final rep = KitchenReportService(db);

    final cab = await k.addItem(name: 'Cabbage', kind: 'wet', buyUnit: 'kg', useUnit: 'kg', factorMilli: 1000);
    final pork = await k.addItem(name: 'Pork', kind: 'wet', buyUnit: 'stick', useUnit: 'stick', factorMilli: 1000);
    await k.recordPurchase(
        date: DateTime(2026, 10, 2), lines: [KPurchaseLine(cab, 10000, 1000), KPurchaseLine(pork, 20000, 300)]);
    await k.transfer(date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(cab, 5000)]);
    await k.transfer(date: DateTime(2026, 10, 3), to: KLoc.bbq, lines: [KTransferLine(pork, 20000)]);
    final salad = await s.addMenu(name: 'Salad', section: KLoc.kitchen, price: 2000);
    await s.setRecipe(salad, [KRecipeLine(cab, 1000)]);
    final stick = await s.addMenu(name: 'Pork BBQ', section: KLoc.bbq, price: 500);
    await s.setRecipe(stick, [KRecipeLine(pork, 1000)]);

    // one bill with both a salad and 4 sticks, one bill with only a salad
    await s.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(salad, 1), KSaleLine(stick, 4)]);
    await s.recordSale(date: DateTime(2026, 10, 5), lines: [KSaleLine(salad, 1)]);

    final bbq = await repo.sales(section: KLoc.bbq);
    expect(bbq.length, 1);
    expect(bbq.single.total, 2000);
    expect(bbq.single.items.map((i) => i.name), ['Pork BBQ']);
    expect((await repo.sales()).length, 2);
    expect(await repo.salesTotal('2026-10-01', '2026-10-31', section: KLoc.bbq), 2000);
    expect(await repo.salesTotal('2026-10-01', '2026-10-31'), 6000);

    final r = await rep.run(ReportType.kSales, oct, section: KLoc.bbq);
    expect(r.rows.single[0], 'Pork BBQ');
    expect(r.totals.first.value, 2000);
    expect(r.series.firstWhere((d) => d.day == '2026-10-04').value, 2000);

    final b = await rep.run(ReportType.kBalance, oct, section: KLoc.bbq);
    expect(b.rows.single[0], 'Pork');
    expect(b.rows.single[4], '16 stick');
  });
}