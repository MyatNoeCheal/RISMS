import 'package:sqflite_common/sqlite_api.dart';

import '../kitchen/kitchen_models.dart';
import '../kitchen/kitchen_sales_service.dart';
import '../kitchen/kitchen_service.dart';
import '../kitchen/kitchen_staff_models.dart';
import '../kitchen/kitchen_staff_service.dart';
import '../services/inventory_service.dart';
import 'demo_data.dart';

/// Fills every module with a few days of realistic sample records, so each screen and report
/// has something to show. Goes through the same services as the screens, so all the rules apply.
///
/// Returns false (and changes nothing) when the kitchen already has items, so it can never be
/// loaded twice. Bar sample products are added only if there are no products yet.
Future<bool> loadSampleData(Database db, {DateTime? now}) async {
  final k = KitchenService(db);
  if ((await k.items()).isNotEmpty) return false;

  final today = now ?? DateTime.now();
  DateTime day(int daysAgo, [int hour = 12]) =>
      DateTime(today.year, today.month, today.day - daysAgo, hour);

  // ------------------------------------------------------------------- bar
  await loadDemoDataIfEmpty(db);
  final inv = InventoryService(db);
  final noSales = (await db.rawQuery('SELECT COUNT(*) AS c FROM sales')).first['c'] as int == 0;
  if (noSales) {
    final byName = {
      for (final r in await db.query('products', columns: ['product_id', 'product_name', 'sell_price']))
        r['product_name'] as String: (r['product_id'] as int, r['sell_price'] as int),
    };
    SaleLine? line(String name, int qty) {
      final p = byName[name];
      return p == null ? null : SaleLine(p.$1, qty, p.$2);
    }

    final bills = [
      (day(1), [('Myanmar', 5), ('Sprite', 6), ('Water', 8)]),
      (day(0, 10), [('Myanmar', 6), ('Coke', 4), ('Tiger', 3)]),
    ];
    for (final bill in bills) {
      final lines = <SaleLine>[];
      for (final i in bill.$2) {
        final l = line(i.$1, i.$2);
        if (l != null) lines.add(l);
      }
      if (lines.isNotEmpty) await inv.recordSale(date: bill.$1, lines: lines);
    }
  }

  // --------------------------------------------------------- kitchen items
  Future<int> item(String name, String kind, String buy, String use, double factor,
          {bool general = false}) =>
      k.addItem(
          name: name,
          kind: kind,
          buyUnit: buy,
          useUnit: use,
          factorMilli: (factor * 1000).round(),
          general: general);

  final cabbage = await item('Cabbage', 'vegetable', 'ပိဿာ', 'ကျပ်သား', 100); // 1 viss = 100 tical
  final tomato = await item('Tomato', 'vegetable', 'ပိဿာ', 'ကျပ်သား', 100);
  final onion = await item('Onion', 'vegetable', 'ပိဿာ', 'ကျပ်သား', 100);
  final pork = await item('Pork stick', 'wet', 'stick', 'stick', 1);
  final chicken = await item('Chicken stick', 'wet', 'stick', 'stick', 1);
  final sauce = await item('Salad sauce', 'dry', 'bottle', 'spoon', 20);
  final rice = await item('Rice', 'dry', 'bag', 'kg', 25);
  final orange = await item('Orange', 'juice', 'kg', 'kg', 1);
  final ginger = await item('Ginger', 'vegetable', 'kg', 'kg', 1);
  // shared by all: used by every department, so it can be moved to each of them
  final oil = await item('Cooking oil', 'dry', 'bottle', 'spoon', 40, general: true);

  // -------------------------------------------------------------- purchases
  final market = await inv.findOrCreateSupplier('Central Market');
  final bbqSupplier = await inv.findOrCreateSupplier('BBQ Supplier');
  await k.recordPurchase(
    date: day(3, 9),
    supplierId: market,
    note: 'Morning market',
    lines: [
      KPurchaseLine(cabbage, 5000, 2000), // 5 viss at 2,000 Ks
      KPurchaseLine(tomato, 3000, 3000),
      KPurchaseLine(onion, 3000, 1500),
      KPurchaseLine(sauce, 5000, 1500),
      KPurchaseLine(orange, 20000, 2500), // 20 kg
      KPurchaseLine(ginger, 5000, 4000), // 5 kg
    ],
  );
  await k.recordPurchase(
    date: day(2, 9),
    supplierId: bbqSupplier,
    lines: [
      KPurchaseLine(pork, 200000, 350),
      KPurchaseLine(chicken, 100000, 400),
      KPurchaseLine(rice, 2000, 60000), // 2 bags
      KPurchaseLine(oil, 3000, 5000), // 3 bottles = 120 spoons
    ],
  );

  // -------------------------------------------------------------- transfers
  await k.transfer(date: day(2, 14), to: KLoc.kitchen, note: 'Day stock', lines: [
    KTransferLine(cabbage, 400000), // 400 tical
    KTransferLine(tomato, 250000),
    KTransferLine(onion, 200000),
    KTransferLine(sauce, 60000), // 60 spoons
    KTransferLine(rice, 10000), // 10 kg
    KTransferLine(oil, 60000), // 60 spoons
  ]);
  await k.transfer(date: day(2, 15), to: KLoc.bbq, lines: [
    KTransferLine(pork, 150000),
    KTransferLine(chicken, 80000),
  ]);

  await k.transfer(date: day(2, 16), to: KLoc.juice, lines: [KTransferLine(orange, 8000)]);
  await k.transfer(date: day(2, 16), to: KLoc.pounded, lines: [KTransferLine(ginger, 2000)]);

  // --------------------------------------------------------- menu + recipes
  final sales = KitchenSalesService(db);
  Future<int> dish(String name, KLoc section, int price, List<(int, double)> recipe,
      {int packing = 0}) async {
    final id = await sales.addMenu(name: name, section: section, price: price, packing: packing);
    await sales.setRecipe(id, [for (final r in recipe) KRecipeLine(r.$1, (r.$2 * 1000).round())]);
    return id;
  }

  final salad = await dish('Tea leaf salad', KLoc.kitchen, 3500,
      [(cabbage, 20), (tomato, 10), (onion, 5), (sauce, 2)],
      packing: 300);
  final friedRice = await dish('Fried rice', KLoc.kitchen, 4000, [(rice, 0.3), (onion, 5), (oil, 2)],
      packing: 300);
  final porkBbq = await dish('Pork BBQ', KLoc.bbq, 700, [(pork, 1)], packing: 100);
  final chickenBbq = await dish('Chicken BBQ', KLoc.bbq, 800, [(chicken, 1)], packing: 100);
  final orangeJuice = await dish('Orange juice', KLoc.juice, 1500, [(orange, 0.25)], packing: 200);
  final poundedGinger = await dish('Pounded ginger', KLoc.pounded, 2000, [(ginger, 0.05)], packing: 150);

  // ------------------------------------------------------------------ sales
  await sales.recordSale(
      date: day(2, 18), lines: [KSaleLine(salad, 6), KSaleLine(friedRice, 5)], note: 'Table 3');
  await sales.recordSale(
      date: day(2, 20), lines: [KSaleLine(porkBbq, 20), KSaleLine(chickenBbq, 10)], note: 'Table 7');
  await sales.recordSale(
      date: day(1, 13), lines: [KSaleLine(salad, 8), KSaleLine(friedRice, 4)]);
  // one bill with a kitchen dish and BBQ dishes together
  await sales.recordSale(
      date: day(1, 19), lines: [KSaleLine(salad, 2), KSaleLine(porkBbq, 30), KSaleLine(chickenBbq, 15)]);
  await sales.recordSale(date: day(0, 11), lines: [KSaleLine(salad, 2), KSaleLine(porkBbq, 12)]);
  await sales.recordSale(date: day(1, 15), lines: [KSaleLine(orangeJuice, 12)]);
  await sales.recordSale(date: day(0, 13), lines: [KSaleLine(poundedGinger, 10)]);
  // a take-away bill: each dish adds its packing price as a service charge
  await sales.recordSale(
      date: day(0, 12),
      lines: [KSaleLine(friedRice, 2), KSaleLine(salad, 1)],
      takeAway: true,
      note: 'Take away');

  // ------------------------------------------------------------------ staff
  final staff = KitchenStaffService(db);
  final mya = await staff.addEmployee(
      name: 'Mya Mya', position: 'Cook', phone: '09 111 222 333', monthlySalary: 250000);
  final aung = await staff.addEmployee(
      name: 'Aung Aung', position: 'BBQ cook', phone: '09 444 555 666', monthlySalary: 220000);
  final su = await staff.addEmployee(name: 'Su Su', position: 'Waitress', monthlySalary: 180000);

  String d(int ago) {
    final x = day(ago);
    return '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
  }

  final marks = {
    mya: [Att.present, Att.present, Att.late, Att.present],
    aung: [Att.present, Att.leave, Att.present, Att.present],
    su: [Att.present, Att.present, Att.absent, Att.present],
  };
  for (final e in marks.entries) {
    for (var i = 0; i < e.value.length; i++) {
      await staff.setAttendance(e.key, d(3 - i), e.value[i]);
    }
  }
  final month = d(0).substring(0, 7);
  await staff.paySalary(
      employeeId: mya, month: month, base: 250000, bonus: 10000, deduction: 0, paidDate: day(0), note: 'Sample');

  await k.transfer(date: day(1, 10), to: KLoc.staff, note: 'Staff meal stock', lines: [
    KTransferLine(cabbage, 50000),
    KTransferLine(onion, 20000),
  ]);
  await staff.issueFood(
      date: day(1, 11),
      note: 'Staff lunch',
      lines: [KFoodLine(cabbage, 50000), KFoodLine(onion, 20000)]);
  await staff.recordExternalFood(date: day(1, 12), amount: 8500, description: 'Fish for staff meal');
  return true;
}