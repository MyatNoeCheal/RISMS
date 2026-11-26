import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../widgets.dart';
import '../dept_stock_page.dart';
import '../../../core/kitchen/kitchen_models.dart';
import 'attendance_view.dart';
import 'employees_view.dart';
import 'salary_view.dart';
import 'staff_food_view.dart';

/// Kitchen staff: employee records, daily attendance, salary payments and staff food.
class StaffPage extends StatefulWidget {
  const StaffPage({super.key});

  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final titles = [l.staffTabEmployees, l.staffTabAttendance, l.staffTabSalary, l.staffTabFood, l.whTabStock];
    final Widget body = switch (_tab) {
      0 => const EmployeesView(),
      1 => const AttendanceView(),
      2 => const SalaryView(),
      3 => const StaffFoodView(),
      _ => const DeptStockPage(loc: KLoc.staff),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${l.navStaff} · ${titles[_tab]}', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        ChipBar(children: [
          for (var i = 0; i < titles.length; i++)
            PillChip(label: titles[i], selected: _tab == i, onTap: () => setState(() => _tab = i)),
        ]),
        const SizedBox(height: 12),
        Expanded(child: body),
      ]),
    );
  }
}