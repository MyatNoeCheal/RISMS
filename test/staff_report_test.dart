import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_staff_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_staff_service.dart';
import 'package:bar_inventory/core/kitchen/staff_report_service.dart';
import 'package:bar_inventory/core/reports/report_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Database db;
  late KitchenStaffService staff;
  late StaffReportService reports;
  const oct = DateRange('2026-10-01', '2026-10-31');

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    staff = KitchenStaffService(db);
    reports = StaffReportService(db);
  });
  tearDown(() => db.close());

  test('payroll lists completed payments in the period with totals', () async {
    final a = await staff.addEmployee(name: 'Aye', monthlySalary: 200000);
    final b = await staff.addEmployee(name: 'Bo', monthlySalary: 100000);
    await staff.paySalary(
        employeeId: a, month: '2026-10', base: 200000, bonus: 10000, deduction: 5000, paidDate: DateTime(2026, 10, 30));
    final voided = await staff.paySalary(
        employeeId: b, month: '2026-10', base: 100000, paidDate: DateTime(2026, 10, 30));
    await staff.voidSalary(voided);

    final r = await reports.run(ReportType.sPayroll, oct);
    expect(r.rows.single, ['2026-10', 'Aye', 200000, 10000, 5000, 205000]);
    expect(r.totals.map((t) => t.value), [205000, 10000, 5000]);
    expect((await reports.run(ReportType.sPayroll, const DateRange('2026-11-01', '2026-11-30'))).rows, isEmpty);
  });

  test('staff food splits WH food and outside food; voided is left out', () async {
    final kitchen = KitchenService(db);
    final c = await kitchen.addItem(
        name: 'Cabbage', kind: 'wet', buyUnit: 'ပိဿာ', useUnit: 'ကျပ်သား', factorMilli: 100000);
    await kitchen.recordPurchase(date: DateTime(2026, 10, 2), lines: [KPurchaseLine(c, 1000, 2000)]);
    await kitchen.transfer(date: DateTime(2026, 10, 2, 9), to: KLoc.staff, lines: [KTransferLine(c, 50000)]);
    await staff.issueFood(date: DateTime(2026, 10, 3), lines: [KFoodLine(c, 30000)], note: 'lunch'); // 600
    await staff.recordExternalFood(date: DateTime(2026, 10, 4), amount: 5000, description: 'Fish');
    final gone = await staff.recordExternalFood(date: DateTime(2026, 10, 5), amount: 999, description: 'x');
    await staff.voidFood(gone);

    final r = await reports.run(ReportType.sFood, oct);
    expect(r.rows.length, 2);
    expect(r.rows[0][2], 'Cabbage 30 ကျပ်သား, lunch');
    expect(r.rows[0][3], 600);
    expect(r.rows[1][2], 'Fish');
    expect(r.totals.map((t) => t.value), [600, 5000, 5600]);
  });
}