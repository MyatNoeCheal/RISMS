/// Attendance statuses stored in k_attendance.
class Att {
  static const present = 'present';
  static const late = 'late';
  static const leave = 'leave';
  static const absent = 'absent';
  static const all = [present, late, leave, absent];
}

class KEmployee {
  final int id;
  final String name;
  final String? position;
  final String? phone;
  final int monthlySalary; // Ks
  final bool active;
  const KEmployee(this.id, this.name, this.position, this.phone, this.monthlySalary, this.active);
}

/// Days of one month, counted per status, for one employee.
class KAttendanceSummary {
  final int employeeId;
  final String name;
  final Map<String, int> days;
  const KAttendanceSummary(this.employeeId, this.name, this.days);

  int count(String status) => days[status] ?? 0;
}

class KSalaryRecord {
  final int id;
  final int employeeId;
  final String employee;
  final String month; // 'YYYY-MM'
  final int base;
  final int bonus;
  final int deduction;
  final int net;
  final String paidDate;
  final String? note;
  final bool voided;
  const KSalaryRecord(this.id, this.employeeId, this.employee, this.month, this.base, this.bonus,
      this.deduction, this.net, this.paidDate, this.note, this.voided);
}

/// An item taken from the main WH for staff meals; [qtyMilli] is in the item's stock unit.
class KFoodLine {
  final int itemId;
  final int qtyMilli;
  const KFoodLine(this.itemId, this.qtyMilli);
}

class KFoodItem {
  final String name;
  final String unit;
  final int qtyMilli;
  final int amount;
  const KFoodItem(this.name, this.unit, this.qtyMilli, this.amount);
}

class KFoodRecord {
  final int id;
  final String date;
  final bool fromWh; // true = taken from the main WH, false = bought outside (expense only)
  final int amount;
  final String? note;
  final bool voided;
  final List<KFoodItem> items;
  const KFoodRecord(this.id, this.date, this.fromWh, this.amount, this.note, this.voided, this.items);
}
