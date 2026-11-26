import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_report_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:bar_inventory/core/reports/report_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late KitchenService kitchen;
  late KitchenSalesService sales;
  late KitchenReportService reports;
  const oct = DateRange('2026-10-01', '2026-10-31');

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    kitchen = KitchenService(db);
    sales = KitchenSalesService(db);
    reports = KitchenReportService(db);
  });
  tearDown(() => db.close());

  // 1 viss (100 tical) of cabbage costs 2000 Ks, so 1 tical costs 20 Ks.
  Future<int> setup() async {
    final cabbage = await kitchen.addItem(
        name: 'Cabbage', kind: 'wet', buyUnit: 'ပိဿာ', useUnit: 'ကျပ်သား', factorMilli: 100000);
    final sup = await db.insert('suppliers', {'supplier_name': 'Market'});
    await kitchen.recordPurchase(
        date: DateTime(2026, 10, 2), lines: [KPurchaseLine(cabbage, 1000, 2000)], supplierId: sup);
    await kitchen.transfer(
        date: DateTime(2026, 10, 3), to: KLoc.kitchen, lines: [KTransferLine(cabbage, 80000)]);
    final salad = await sales.addMenu(name: 'Salad', section: KLoc.kitchen, price: 1000);
    await sales.setRecipe(salad, [KRecipeLine(cabbage, 10000)]); // 10 tical = 200 Ks
    await sales.recordSale(date: DateTime(2026, 10, 4), lines: [KSaleLine(salad, 3)]); // 30 tical
    return salad;
  }

  test('sales by dish: revenue, recipe cost, profit, margin and per-day chart', () async {
    await setup();
    final r = await reports.run(ReportType.kSales, oct);
    expect(r.rows.length, 1);
    final row = r.rows.single;
    expect(row[0], 'Salad');
    expect(row[2], 3);
    expect(row[3], 3000); // revenue
    expect(row[4], 600); // 3 servings x 200 Ks
    expect(row[5], 2400);
    expect(row[6], 80.0);
    expect(r.totals.map((t) => t.value), [3000, 2400, 80.0]);
    expect(r.series.length, 31);
    expect(r.series.firstWhere((d) => d.day == '2026-10-04').value, 3000);
  });

  test('voided sales are left out; other months are empty', () async {
    await setup();
    final id = (await db.query('k_sales')).single['sale_id'] as int;
    await sales.voidSale(id);
    expect((await reports.run(ReportType.kSales, oct)).rows, isEmpty);
    expect((await reports.run(ReportType.kSales, const DateRange('2026-11-01', '2026-11-30'))).rows, isEmpty);
  });

  test('purchases list each line with its supplier and total', () async {
    await setup();
    final r = await reports.run(ReportType.kPurchases, oct);
    expect(r.rows.single, ['2026-10-02', 'Market', 'Cabbage', '1 ပိဿာ', 2000, 2000]);
    expect(r.totals.single.value, 2000);
  });

  test('section stock: received, used and remaining at the end of the period', () async {
    await setup();
    final r = await reports.run(ReportType.kBalance, oct);
    final row = r.rows.single;
    expect(row[0], 'Cabbage');
    expect((row[1] as Code).value, 'kitchen');
    expect(row[2], '80 ကျပ်သား');
    expect(row[3], '30 ကျပ်သား');
    expect(row[4], '50 ကျပ်သား');
    expect(r.totals.single.value, 1000); // 50 tical x 20 Ks

    // before the transfer nothing had arrived yet
    final early = await reports.run(ReportType.kBalance, const DateRange('2026-10-01', '2026-10-02'));
    expect(early.rows, isEmpty);
  });
}