import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_staff_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_staff_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Database db;
  late KitchenService kitchen;
  late KitchenStaffService svc;

  setUp(() async {
    db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    kitchen = KitchenService(db);
    svc = KitchenStaffService(db);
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

  test('employees: rules, hide, delete only without records', () async {
    await expectRule(() => svc.addEmployee(name: ' ', monthlySalary: 1), RuleCode.nameRequired);
    await expectRule(() => svc.addEmployee(name: 'Mya', monthlySalary: -1), RuleCode.invalidPrice);
    final id = await svc.addEmployee(
        name: 'Mya', position: 'Cook', phone: ' 0912 ', monthlySalary: 200000);
    await expectRule(() => svc.addEmployee(name: 'mya', monthlySalary: 1), RuleCode.duplicateName);

    await svc.updateEmployee(id: id, name: 'Mya Mya', position: '', phone: '0912', monthlySalary: 250000);
    final e = (await svc.employees()).single;
    expect([e.name, e.position, e.phone, e.monthlySalary], ['Mya Mya', null, '0912', 250000]);

    await svc.setEmployeeActive(id, false);
    expect((await svc.employees()).single.active, false);

    await svc.setAttendance(id, '2026-10-05', Att.present);
    await expectRule(() => svc.deleteEmployee(id), RuleCode.hasHistory);
    await svc.setAttendance(id, '2026-10-05', null);
    await svc.deleteEmployee(id);
    expect(await svc.employees(), isEmpty);
    await expectRule(() => svc.deleteEmployee(id), RuleCode.recordNotFound);
  });

  test('attendance: one status per day, changeable, summarised by month', () async {
    final a = await svc.addEmployee(name: 'Aye', monthlySalary: 100000);
    final b = await svc.addEmployee(name: 'Bo', monthlySalary: 100000);
    await expectRule(() => svc.setAttendance(a, '2026-10-01', 'sleeping'), RuleCode.invalidQuantity);
    await expectRule(() => svc.setAttendance(999, '2026-10-01', Att.present), RuleCode.recordNotFound);

    await svc.setAttendance(a, '2026-10-01', Att.present);
    await svc.setAttendance(a, '2026-10-02', Att.late);
    await svc.setAttendance(a, '2026-10-03', Att.absent);
    await svc.setAttendance(a, '2026-10-03', Att.leave); // changed
    await svc.setAttendance(b, '2026-10-01', Att.present);
    await svc.setAttendance(a, '2026-11-01', Att.present);

    expect(await svc.attendanceOn('2026-10-03'), {a: Att.leave});
    final s = await svc.attendanceSummary('2026-10');
    final sa = s.firstWhere((x) => x.employeeId == a);
    expect([sa.count(Att.present), sa.count(Att.late), sa.count(Att.leave), sa.count(Att.absent)],
        [1, 1, 1, 0]);
    expect(s.firstWhere((x) => x.employeeId == b).count(Att.present), 1);
  });

  test('salary: net amount, one payment per month, void and delete', () async {
    final id = await svc.addEmployee(name: 'Aye', monthlySalary: 200000);
    final d = DateTime(2026, 10, 30);
    await expectRule(
        () => svc.paySalary(employeeId: id, month: '2026-10', base: 100, deduction: 200, paidDate: d),
        RuleCode.invalidPrice);
    await expectRule(
        () => svc.paySalary(employeeId: id, month: 'Oct', base: 100, paidDate: d), RuleCode.invalidQuantity);

    final sid = await svc.paySalary(
        employeeId: id, month: '2026-10', base: 200000, bonus: 10000, deduction: 5000, paidDate: d, note: 'ok');
    final r = (await svc.salaries()).single;
    expect([r.employee, r.base, r.bonus, r.deduction, r.net, r.paidDate, r.voided],
        ['Aye', 200000, 10000, 5000, 205000, '2026-10-30', false]);
    await expectRule(
        () => svc.paySalary(employeeId: id, month: '2026-10', base: 1, paidDate: d), RuleCode.salaryExists);
    await expectRule(() => svc.deleteVoidedSalary(sid), RuleCode.notVoided);

    await svc.voidSalary(sid);
    await expectRule(() => svc.voidSalary(sid), RuleCode.alreadyVoided);
    // after a void the month can be paid again
    final again = await svc.paySalary(employeeId: id, month: '2026-10', base: 200000, paidDate: d);
    expect((await svc.salaries(month: '2026-10')).length, 2);
    await svc.deleteVoidedSalary(sid);
    expect((await svc.salaries()).single.id, again);
    expect(await svc.salaries(month: '2026-11'), isEmpty);
  });

  group('staff food', () {
    Future<int> stocked() async {
      final cabbage = await kitchen.addItem(
          name: 'Cabbage', kind: 'wet', buyUnit: 'ပိဿာ', useUnit: 'ကျပ်သား', factorMilli: 100000);
      await kitchen.recordPurchase(
          date: DateTime(2026, 10, 2), lines: [KPurchaseLine(cabbage, 1000, 2000)]); // 20 Ks per tical
      return cabbage;
    }

    test('food comes from what was moved to Staff and is costed at the buying price', () async {
      final c = await stocked();
      await kitchen.transfer(
          date: DateTime(2026, 10, 2, 9), to: KLoc.staff, lines: [KTransferLine(c, 100000)]);
      await expectRule(() => svc.issueFood(date: DateTime(2026, 10, 3), lines: []), RuleCode.noItems);
      await expectRule(
          () => svc.issueFood(date: DateTime(2026, 10, 3), lines: [KFoodLine(c, 100001)]),
          RuleCode.notEnoughStock);
      expect(await svc.food(), isEmpty);

      final id = await svc.issueFood(
          date: DateTime(2026, 10, 3), lines: [KFoodLine(c, 30000)], note: 'lunch');
      expect(await kitchen.stock(c, KLoc.staff), 70000);
      expect(await kitchen.stock(c, KLoc.wh), 0);
      final f = (await svc.food()).single;
      expect([f.id, f.fromWh, f.amount, f.note, f.voided], [id, true, 600, 'lunch', false]);
      expect([f.items.single.name, f.items.single.qtyMilli, f.items.single.amount],
          ['Cabbage', 30000, 600]);

      // an item already used for staff food cannot be deleted
      await expectRule(() => kitchen.deleteItem(c), RuleCode.hasHistory);

      await svc.voidFood(id);
      expect(await kitchen.stock(c, KLoc.staff), 100000);
      await expectRule(() => svc.voidFood(id), RuleCode.alreadyVoided);
      await svc.deleteVoidedFood(id);
      expect(await svc.food(), isEmpty);
      expect(await kitchen.stock(c, KLoc.staff), 100000);
    });

    test('staff food is refused while nothing was moved to Staff', () async {
      final c = await stocked();
      await expectRule(
          () => svc.issueFood(date: DateTime(2026, 10, 3), lines: [KFoodLine(c, 1000)]),
          RuleCode.notEnoughStock); // all of it is still in the WH
      expect(await kitchen.stock(c, KLoc.wh), 100000);
    });

    test('food bought outside is an expense only and never touches the WH', () async {
      final c = await stocked();
      await expectRule(
          () => svc.recordExternalFood(date: DateTime(2026, 10, 3), amount: 5000, description: ' '),
          RuleCode.nameRequired);
      await expectRule(
          () => svc.recordExternalFood(date: DateTime(2026, 10, 3), amount: 0, description: 'Fish'),
          RuleCode.invalidPrice);
      final id =
          await svc.recordExternalFood(date: DateTime(2026, 10, 3), amount: 5000, description: 'Fish');
      final f = (await svc.food()).single;
      expect([f.fromWh, f.amount, f.note, f.items], [false, 5000, 'Fish', isEmpty]);
      expect(await kitchen.stock(c, KLoc.wh), 100000);

      await expectRule(() => svc.deleteVoidedFood(id), RuleCode.notVoided);
      await svc.voidFood(id);
      expect((await svc.food()).single.voided, true);
      await svc.deleteVoidedFood(id);
      expect(await svc.food(), isEmpty);
    });
  });
}