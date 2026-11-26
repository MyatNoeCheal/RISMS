import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/kitchen/kitchen_models.dart';
import 'package:bar_inventory/core/kitchen/kitchen_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_sales_repo.dart';
import 'package:bar_inventory/core/kitchen/kitchen_service.dart';
import 'package:bar_inventory/core/kitchen/kitchen_staff_service.dart';
import 'package:bar_inventory/core/seed/sample_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  // Run on several dates, including the 1st and 2nd of a month and a leap day.
  for (final now in [DateTime(2026, 11, 3, 15), DateTime(2026, 11, 1, 9), DateTime(2026, 3, 2, 9), DateTime(2028, 3, 1, 9)]) {
    test('sample data loads cleanly on $now and only once', () async {
      final db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
      addTearDown(db.close);
      expect(await loadSampleData(db, now: now), true);
      expect(await loadSampleData(db, now: now), false);

      final k = KitchenService(db);
      final repo = KitchenRepo(db);
      expect((await k.items()).length, 10);
      final stock = {for (final r in await repo.stockRows()) r.item.name: r};
      // WH: cabbage 500 - 400 to Kitchen - 50 to Staff (all of it eaten at the staff lunch)
      expect(stock['Cabbage']!.whMilli, 50000);
      expect(stock['Cabbage']!.staffMilli, 0);
      // Kitchen cabbage: 400 - 20 x (6 + 8 + 2 + 2 + 1) servings of salad
      expect(stock['Cabbage']!.kitchenMilli, 400000 - 20000 * 19);
      // Cooking oil is shared by all: 3 bottles = 120 spoons, 60 moved to the Kitchen,
      // 2 per fried rice x 11 used there
      expect(stock['Cooking oil']!.item.general, true);
      expect(stock['Cooking oil']!.whMilli, 60000);
      expect(stock['Cooking oil']!.kitchenMilli, 60000 - 22000);
      // Juice and Pounded: their own stock, menu and sales
      expect(stock['Orange']!.item.group, 'juice');
      expect(stock['Orange']!.whMilli, 12000);
      expect(stock['Orange']!.juiceMilli, 8000 - 12 * 250);
      expect(stock['Ginger']!.item.group, 'vegetable');
      expect(stock['Ginger']!.poundedMilli, 2000 - 10 * 50);
      expect(stock['Cabbage']!.item.group, 'vegetable');
      // BBQ pork: 150 - (20 + 30 + 12)
      expect(stock['Pork stick']!.bbqMilli, 150000 - 62000);

      final salesRepo = KitchenSalesRepo(db);
      final allSales = await salesRepo.sales();
      expect(allSales.length, 8);
      final takeAway = allSales.where((s) => s.takeAway).toList();
      expect(takeAway.length, 1);
      expect(takeAway.first.serviceCharge, 2 * 300 + 300);
      expect(takeAway.first.total, 2 * (4000 + 300) + (3500 + 300));
      expect((await salesRepo.sales(section: KLoc.bbq)).length, 3);
      expect((await salesRepo.sales(section: KLoc.juice)).length, 1);
      expect((await salesRepo.sales(section: KLoc.pounded)).length, 1);
      expect((await KitchenStaffService(db).employees()).length, 3);
      expect((await KitchenStaffService(db).food()).length, 2);
      expect((await db.rawQuery('SELECT COUNT(*) AS c FROM sales')).first['c'], 2);
    });
  }
}