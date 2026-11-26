import 'package:flutter/widgets.dart';
import 'package:sqflite_common/sqlite_api.dart';

import 'app_settings.dart';
import 'core/kitchen/kitchen_repo.dart';
import 'core/kitchen/kitchen_report_service.dart';
import 'core/kitchen/kitchen_sales_repo.dart';
import 'core/kitchen/kitchen_sales_service.dart';
import 'core/kitchen/kitchen_service.dart';
import 'core/kitchen/kitchen_staff_service.dart';
import 'core/kitchen/staff_report_service.dart';
import 'core/repo/catalog_repo.dart';
import 'core/repo/history_repo.dart';
import 'core/reports/report_service.dart';
import 'core/services/catalog_service.dart';
import 'core/services/inventory_service.dart';
import 'core/services/pin_service.dart';

/// Gives every screen access to the database and the services.
class AppScope extends InheritedWidget {
  final Database db;
  final AppSettings settings;
  final InventoryService inventory;
  final PinService pin;
  final CatalogRepo catalog; // read-only lookups for the screens
  final CatalogService manage; // add / edit products, categories, sizes
  final ReportService reports; // read-only reports
  final HistoryRepo history; // past sales and purchases
  final KitchenService kitchen; // kitchen items and purchases
  final KitchenRepo kitchenRepo; // kitchen lists
  final KitchenSalesService kitchenSales; // kitchen menu, recipes, sales
  final KitchenSalesRepo kitchenSalesRepo; // kitchen sale lists
  final KitchenReportService kitchenReports; // kitchen reports
  final StaffReportService staffReports; // staff reports
  final KitchenStaffService kitchenStaff; // employees, attendance, salaries, staff food

  AppScope({super.key, required this.db, required this.settings, required super.child})
      : inventory = InventoryService(db),
        pin = PinService(db),
        catalog = CatalogRepo(db),
        manage = CatalogService(db),
        reports = ReportService(db),
        history = HistoryRepo(db),
        kitchen = KitchenService(db),
        kitchenRepo = KitchenRepo(db),
        kitchenSales = KitchenSalesService(db),
        kitchenSalesRepo = KitchenSalesRepo(db),
        kitchenReports = KitchenReportService(db),
        kitchenStaff = KitchenStaffService(db),
        staffReports = StaffReportService(db);

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => db != oldWidget.db;
}