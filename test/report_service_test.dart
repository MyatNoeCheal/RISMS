import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/ledger/ledger.dart';
import 'package:bar_inventory/core/reports/csv.dart';
import 'package:bar_inventory/core/reports/report_models.dart';
import 'package:bar_inventory/core/reports/report_service.dart';
import 'package:bar_inventory/core/services/inventory_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  const october = DateRange('2026-10-01', '2026-10-31');

  Database? open;

  // The in-memory database is shared by path, so close it after every test.
  tearDown(() async {
    await open?.close();
    open = null;
  });

  Future<(ReportService, InventoryService, int, int)> setUp() async {
    final db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    open = db;
    final inv = InventoryService(db);
    final cat = await db.insert('categories', {'category_name': 'Beer'});
    final tiger = await db.insert('products', {'product_name': 'Tiger', 'category_id': cat});
    final myanmar = await db.insert('products', {'product_name': 'Myanmar', 'category_id': cat});
    await inv.recordPurchase(
        date: DateTime(2026, 10, 1),
        lines: [PurchaseLine(tiger, 10, 2100), PurchaseLine(myanmar, 10, 1900)]);
    await inv.transfer(
        date: DateTime(2026, 10, 2),
        lines: [TransferLine(tiger, 8), TransferLine(myanmar, 8)]);
    return (ReportService(db), inv, tiger, myanmar);
  }

  test('sales report: totals, profit, margin and the day-by-day chart', () async {
    final (rep, inv, tiger, myanmar) = await setUp();
    await inv.recordSale(date: DateTime(2026, 10, 3, 20), lines: [
      SaleLine(tiger, 2, 3500), // 7000 sales, cost 4200
      SaleLine(myanmar, 1, 3000), // 3000 sales, cost 1900
    ]);
    final r = await rep.run(ReportType.sales, october);

    expect(r.totals[0].value, 10000); // sales
    expect(r.totals[1].value, 3900); // profit
    expect(r.totals[2].value, 39.0); // margin %
    expect(r.rows.first[0], 'Tiger'); // best seller first (no size set)
    expect(r.rows.first[2], 7000);
    expect(r.series.length, 31);
    expect(r.series[2].value, 10000); // 3 October
    expect(r.series[0].value, 0);
  });

  test('voided sales are left out of sales and profit', () async {
    final (rep, inv, tiger, _) = await setUp();
    final id = await inv.recordSale(date: DateTime(2026, 10, 3), lines: [SaleLine(tiger, 2, 3500)]);
    await inv.voidSale(id);
    final r = await rep.run(ReportType.sales, october);
    expect(r.totals[0].value, 0);
    expect(r.rows, isEmpty);
    expect(r.totals[2].value, 0.0); // no division by zero
  });

  test('sales outside the range are not counted; last month works', () async {
    final (rep, inv, tiger, _) = await setUp();
    await inv.recordSale(date: DateTime(2026, 10, 3), lines: [SaleLine(tiger, 1, 3500)]);
    final r = await rep.run(ReportType.sales, DateRange.lastMonth(DateTime(2026, 11, 15)));
    expect(r.range.from, '2026-10-01');
    expect(r.range.to, '2026-10-31');
    expect(r.totals[0].value, 3500);
    final none = await rep.run(ReportType.sales, const DateRange('2026-09-01', '2026-09-30'));
    expect(none.totals[0].value, 0);
  });

  test('profit report lists every product, most profitable first', () async {
    final (rep, inv, tiger, myanmar) = await setUp();
    await inv.recordSale(date: DateTime(2026, 10, 3), lines: [
      SaleLine(myanmar, 5, 3000), // profit 5500
      SaleLine(tiger, 1, 3500), // profit 1400
    ]);
    final r = await rep.run(ReportType.profit, october);
    expect(r.rows.map((x) => x[0]), ['Myanmar', 'Tiger']);
    expect(r.rows.first[4], 5500);
  });

  test('purchases, transfers, daily and monthly reports', () async {
    final (rep, inv, tiger, _) = await setUp();
    await inv.recordSale(date: DateTime(2026, 10, 3), lines: [SaleLine(tiger, 2, 3500)]);

    final p = await rep.run(ReportType.purchases, october);
    expect(p.rows.length, 2);
    expect(p.totals[0].value, 10 * 2100 + 10 * 1900);

    final t = await rep.run(ReportType.transfers, october);
    expect(t.totals[0].value, 16);

    final d = await rep.run(ReportType.daily, october);
    expect(d.rows.map((x) => x[0]), ['2026-10-01', '2026-10-03']);
    expect(d.rows[1][1], 7000);

    final m = await rep.run(ReportType.monthly, october);
    expect(m.rows.single, ['2026-10', 7000, 4200, 2800, 40000]);
  });

  test('stock report values stock at the latest purchase cost', () async {
    final (rep, inv, tiger, _) = await setUp();
    await inv.recordSale(date: DateTime(2026, 10, 3), lines: [SaleLine(tiger, 2, 3500)]);
    final r = await rep.run(ReportType.stock, october);
    final row = r.rows.firstWhere((x) => x[0] == 'Tiger');
    expect(row.sublist(1), [2, 6, 8, 8 * 2100]); // WH 2, Sale 6, total 8
    expect(r.totals[0].value, 8 + 10);
  });

  test('DateRange helpers', () {
    expect(DateRange.thisMonth(DateTime(2026, 10, 26)).from, '2026-10-01');
    expect(DateRange.lastMonth(DateTime(2026, 1, 5)).from, '2025-12-01');
    expect(DateRange.lastMonth(DateTime(2026, 1, 5)).to, '2025-12-31');
    expect(const DateRange('2026-02-27', '2026-03-01').days(),
        ['2026-02-27', '2026-02-28', '2026-03-01']);
  });

  test('CSV quotes commas and quotes and starts with a BOM', () {
    final s = buildCsv(['a', 'b'], [
      ['x,y', 'he said "hi"'],
      ['1', '2'],
    ]);
    expect(s.startsWith('﻿'), isTrue);
    expect(s.contains('"x,y","he said ""hi"""'), isTrue);
    expect(s.endsWith('1,2\r\n'), isTrue);
  });
}