import 'package:sqflite_common/sqlite_api.dart';

import '../errors.dart';
import '../ledger/ledger.dart' show ymd, ymdHms;
import 'kitchen_staff_models.dart';
import 'qty.dart';

/// Kitchen staff: employee records, daily attendance, salary payments and staff food.
/// Staff food taken from the main WH reduces WH stock; food bought outside is only an expense.
class KitchenStaffService {
  final Database db;
  const KitchenStaffService(this.db);

  // ---------------------------------------------------------------- employees

  Future<List<KEmployee>> employees() async {
    final rows = await db.query('k_employees', orderBy: 'is_active DESC, emp_name COLLATE NOCASE');
    return [
      for (final r in rows)
        KEmployee(r['employee_id'] as int, r['emp_name'] as String, r['position'] as String?,
            r['phone'] as String?, r['monthly_salary'] as int, r['is_active'] == 1),
    ];
  }

  String? _opt(String? s) {
    final t = s?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  String _cleanName(String name) {
    final n = name.trim();
    if (n.isEmpty) throw const RuleException(RuleCode.nameRequired);
    return n;
  }

  Future<void> _checkDuplicate(String name, int exceptId) async {
    final rows = await db.rawQuery(
        'SELECT 1 FROM k_employees WHERE emp_name = ? COLLATE NOCASE AND employee_id != ? LIMIT 1',
        [name, exceptId]);
    if (rows.isNotEmpty) throw const RuleException(RuleCode.duplicateName);
  }

  Future<int> addEmployee(
      {required String name, String? position, String? phone, required int monthlySalary}) async {
    final n = _cleanName(name);
    if (monthlySalary < 0) throw const RuleException(RuleCode.invalidPrice);
    await _checkDuplicate(n, -1);
    return db.insert('k_employees', {
      'emp_name': n,
      'position': _opt(position),
      'phone': _opt(phone),
      'monthly_salary': monthlySalary,
    });
  }

  Future<void> updateEmployee(
      {required int id,
      required String name,
      String? position,
      String? phone,
      required int monthlySalary}) async {
    final n = _cleanName(name);
    if (monthlySalary < 0) throw const RuleException(RuleCode.invalidPrice);
    await _checkDuplicate(n, id);
    await db.update(
        'k_employees',
        {
          'emp_name': n,
          'position': _opt(position),
          'phone': _opt(phone),
          'monthly_salary': monthlySalary,
        },
        where: 'employee_id = ?',
        whereArgs: [id]);
  }

  Future<void> setEmployeeActive(int id, bool active) => db.update(
      'k_employees', {'is_active': active ? 1 : 0}, where: 'employee_id = ?', whereArgs: [id]);

  /// Only an employee with no attendance or salary records can be deleted; otherwise hide them.
  Future<void> deleteEmployee(int id) async {
    final rows = await db.query('k_employees',
        columns: ['emp_name'], where: 'employee_id = ?', whereArgs: [id]);
    if (rows.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    for (final t in const ['k_attendance', 'k_salaries']) {
      final c = (await db.rawQuery('SELECT COUNT(*) AS c FROM $t WHERE employee_id = ?', [id]))
          .first['c'] as int;
      if (c > 0) throw RuleException(RuleCode.hasHistory, {'name': '${rows.first['emp_name']}'});
    }
    await db.delete('k_employees', where: 'employee_id = ?', whereArgs: [id]);
  }

  // --------------------------------------------------------------- attendance

  /// Status of every employee on one day ('YYYY-MM-DD'); employees not marked are missing.
  Future<Map<int, String>> attendanceOn(String day) async {
    final rows = await db.query('k_attendance', where: 'att_day = ?', whereArgs: [day]);
    return {for (final r in rows) r['employee_id'] as int: r['status'] as String};
  }

  /// Marks (or, with a null status, clears) one employee's attendance for a day.
  Future<void> setAttendance(int employeeId, String day, String? status) async {
    if (status == null) {
      await db.delete('k_attendance',
          where: 'employee_id = ? AND att_day = ?', whereArgs: [employeeId, day]);
      return;
    }
    if (!Att.all.contains(status)) throw const RuleException(RuleCode.invalidQuantity);
    final e = await db.query('k_employees', where: 'employee_id = ?', whereArgs: [employeeId]);
    if (e.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    await db.insert('k_attendance', {'employee_id': employeeId, 'att_day': day, 'status': status},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Counts per status for each active employee in a month ('YYYY-MM').
  Future<List<KAttendanceSummary>> attendanceSummary(String month) async {
    final emps = await employees();
    final rows = await db.rawQuery(
        'SELECT employee_id AS id, status AS s, COUNT(*) AS c FROM k_attendance '
        "WHERE substr(att_day, 1, 7) = ? GROUP BY employee_id, status",
        [month]);
    final by = <int, Map<String, int>>{};
    for (final r in rows) {
      (by[r['id'] as int] ??= {})[r['s'] as String] = r['c'] as int;
    }
    return [
      for (final e in emps)
        if (e.active || by.containsKey(e.id)) KAttendanceSummary(e.id, e.name, by[e.id] ?? {}),
    ];
  }

  // ----------------------------------------------------------------- salaries

  /// One salary payment per employee and month. Net = base + bonus - deduction.
  Future<int> paySalary({
    required int employeeId,
    required String month,
    required int base,
    int bonus = 0,
    int deduction = 0,
    required DateTime paidDate,
    String? note,
  }) async {
    if (base < 0 || bonus < 0 || deduction < 0) throw const RuleException(RuleCode.invalidPrice);
    final net = base + bonus - deduction;
    if (net < 0) throw const RuleException(RuleCode.invalidPrice);
    if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(month)) throw const RuleException(RuleCode.invalidQuantity);
    return db.transaction((tx) async {
      final e = await tx.query('k_employees', where: 'employee_id = ?', whereArgs: [employeeId]);
      if (e.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      final dup = await tx.query('k_salaries',
          where: "employee_id = ? AND salary_month = ? AND status = 'completed'",
          whereArgs: [employeeId, month]);
      if (dup.isNotEmpty) throw const RuleException(RuleCode.salaryExists);
      return tx.insert('k_salaries', {
        'employee_id': employeeId,
        'salary_month': month,
        'base_amount': base,
        'bonus': bonus,
        'deduction': deduction,
        'net_amount': net,
        'paid_date': ymd(paidDate),
        'note': _opt(note),
      });
    });
  }

  Future<List<KSalaryRecord>> salaries({String? month, int limit = 300}) async {
    final rows = await db.rawQuery(
        'SELECT s.*, e.emp_name AS name FROM k_salaries s '
        'JOIN k_employees e ON e.employee_id = s.employee_id '
        '${month == null ? '' : 'WHERE s.salary_month = ? '}'
        'ORDER BY s.salary_month DESC, s.salary_id DESC LIMIT $limit',
        [if (month != null) month]);
    return [
      for (final r in rows)
        KSalaryRecord(
            r['salary_id'] as int,
            r['employee_id'] as int,
            r['name'] as String,
            r['salary_month'] as String,
            r['base_amount'] as int,
            r['bonus'] as int,
            r['deduction'] as int,
            r['net_amount'] as int,
            r['paid_date'] as String,
            r['note'] as String?,
            r['status'] == 'voided'),
    ];
  }

  Future<void> voidSalary(int id) async {
    final n = await db.update('k_salaries', {'status': 'voided'},
        where: "salary_id = ? AND status = 'completed'", whereArgs: [id]);
    if (n == 0) throw const RuleException(RuleCode.alreadyVoided);
  }

  Future<void> deleteVoidedSalary(int id) async {
    final r = await db.query('k_salaries', where: 'salary_id = ?', whereArgs: [id]);
    if (r.isEmpty) throw const RuleException(RuleCode.recordNotFound);
    if (r.first['status'] != 'voided') throw const RuleException(RuleCode.notVoided);
    await db.delete('k_salaries', where: 'salary_id = ?', whereArgs: [id]);
  }

  // --------------------------------------------------------------- staff food

  /// Items taken from the main WH for staff meals. WH stock goes down; the cost is recorded at
  /// each item's latest buying price. Refused if the WH does not have enough.
  Future<int> issueFood({
    required DateTime date,
    required List<KFoodLine> lines,
    String? note,
  }) async {
    if (lines.isEmpty) throw const RuleException(RuleCode.noItems);
    for (final l in lines) {
      if (l.qtyMilli < 1) throw const RuleException(RuleCode.invalidQuantity);
    }
    return db.transaction((tx) async {
      final want = <int, int>{};
      for (final l in lines) {
        want[l.itemId] = (want[l.itemId] ?? 0) + l.qtyMilli;
      }
      // staff food comes from what was transferred to Staff
      final locOf = <int, String>{};
      for (final e in want.entries) {
        final rows = await tx.query('k_items', where: 'item_id = ?', whereArgs: [e.key]);
        if (rows.isEmpty) throw const RuleException(RuleCode.productNotFound);
        const loc = 'staff';
        locOf[e.key] = loc;
        final have = (await tx.rawQuery(
                'SELECT COALESCE(SUM(qty_milli), 0) AS s FROM k_ledger '
                'WHERE item_id = ? AND location = ? AND voided = 0',
                [e.key, loc]))
            .first['s'] as int;
        if (have < e.value) {
          throw RuleException(RuleCode.notEnoughStock, {
            'product': '${rows.first['item_name']}',
            'have': fmtMilli(have),
            'wanted': fmtMilli(e.value),
            'location': loc,
          });
        }
      }
      final id = await tx.insert('k_staff_food', {
        'food_date': ymdHms(date),
        'source': 'wh',
        'amount': 0,
        'note': _opt(note),
      });
      var total = 0;
      for (final l in lines) {
        final item = (await tx.query('k_items', where: 'item_id = ?', whereArgs: [l.itemId])).first;
        final price = (await tx.rawQuery(
                'SELECT pi.unit_price AS p FROM k_purchase_items pi '
                'JOIN k_purchases pu ON pu.purchase_id = pi.purchase_id '
                "WHERE pi.item_id = ? AND pu.status = 'completed' "
                'ORDER BY pu.purchase_date DESC, pi.purchase_item_id DESC LIMIT 1',
                [l.itemId]))
            .map((r) => r['p'] as int)
            .firstOrNull ??
            0;
        final f = item['factor_milli'] as int;
        final amount = (l.qtyMilli * price + f ~/ 2) ~/ f;
        total += amount;
        await tx.insert('k_staff_food_items',
            {'food_id': id, 'item_id': l.itemId, 'qty_milli': l.qtyMilli, 'amount': amount});
        await tx.insert('k_ledger', {
          'item_id': l.itemId,
          'location': locOf[l.itemId],
          'qty_milli': -l.qtyMilli,
          'event_type': 'employee_use',
          'event_date': ymdHms(date),
          'event_day': ymd(date),
          'ref_id': id,
        });
      }
      await tx.update('k_staff_food', {'amount': total}, where: 'food_id = ?', whereArgs: [id]);
      return id;
    });
  }

  /// Food bought outside for staff: only an expense, the main WH is not touched.
  Future<int> recordExternalFood({
    required DateTime date,
    required int amount,
    required String description,
  }) async {
    final d = description.trim();
    if (d.isEmpty) throw const RuleException(RuleCode.nameRequired);
    if (amount < 1) throw const RuleException(RuleCode.invalidPrice);
    return db.insert('k_staff_food', {
      'food_date': ymdHms(date),
      'source': 'external',
      'amount': amount,
      'note': d,
    });
  }

  Future<List<KFoodRecord>> food({int limit = 300}) async {
    final heads = await db.rawQuery(
        'SELECT food_id AS id, food_date AS d, source, amount, note, status FROM k_staff_food '
        'ORDER BY food_date DESC, food_id DESC LIMIT ?',
        [limit]);
    if (heads.isEmpty) return const [];
    final ids = heads.map((h) => h['id'] as int).join(',');
    final rows = await db.rawQuery(
        'SELECT fi.food_id AS rid, i.item_name AS name, i.use_unit AS unit, '
        'fi.qty_milli AS q, fi.amount AS a '
        'FROM k_staff_food_items fi JOIN k_items i ON i.item_id = fi.item_id '
        'WHERE fi.food_id IN ($ids) ORDER BY fi.food_item_id');
    final by = <int, List<KFoodItem>>{};
    for (final r in rows) {
      (by[r['rid'] as int] ??= [])
          .add(KFoodItem(r['name'] as String, r['unit'] as String, r['q'] as int, r['a'] as int));
    }
    return [
      for (final h in heads)
        KFoodRecord(h['id'] as int, h['d'] as String, h['source'] == 'wh', h['amount'] as int,
            h['note'] as String?, h['status'] == 'voided', by[h['id'] as int] ?? const []),
    ];
  }

  /// Gives WH stock back (food from the WH) or just cancels the expense (external food).
  Future<void> voidFood(int id) async {
    await db.transaction((tx) async {
      final f = await tx.query('k_staff_food',
          where: "food_id = ? AND status = 'completed'", whereArgs: [id]);
      if (f.isEmpty) throw const RuleException(RuleCode.alreadyVoided);
      await tx.update('k_ledger', {'voided': 1},
          where: "event_type = 'employee_use' AND ref_id = ? AND voided = 0", whereArgs: [id]);
      await tx.update('k_staff_food', {'status': 'voided'}, where: 'food_id = ?', whereArgs: [id]);
    });
  }

  Future<void> deleteVoidedFood(int id) async {
    await db.transaction((tx) async {
      final f = await tx.query('k_staff_food', where: 'food_id = ?', whereArgs: [id]);
      if (f.isEmpty) throw const RuleException(RuleCode.recordNotFound);
      if (f.first['status'] != 'voided') throw const RuleException(RuleCode.notVoided);
      await tx.delete('k_ledger', where: "event_type = 'employee_use' AND ref_id = ?", whereArgs: [id]);
      await tx.delete('k_staff_food_items', where: 'food_id = ?', whereArgs: [id]);
      await tx.delete('k_staff_food', where: 'food_id = ?', whereArgs: [id]);
    });
  }
}