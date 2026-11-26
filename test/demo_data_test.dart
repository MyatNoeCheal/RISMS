import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/ledger/ledger.dart';
import 'package:bar_inventory/core/repo/catalog_repo.dart';
import 'package:bar_inventory/core/seed/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test('demo data creates priced products with stock in Sale and WH', () async {
    final db = await AppDatabase.open(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    await loadDemoDataIfEmpty(db);
    await loadDemoDataIfEmpty(db); // second call does nothing

    final products = await CatalogRepo(db).products();
    expect(products.length, 7);
    final myanmar = products.firstWhere((p) => p.name == 'Myanmar');
    expect(myanmar.label, 'Myanmar Bottle');
    expect(myanmar.price, 3000);

    final cats = await CatalogRepo(db).categories();
    expect(cats.map((c) => c.name), ['Beer', 'Whisky', 'Soft drinks', 'Water']);
    final beer = cats.firstWhere((c) => c.name == 'Beer');
    expect(products.where((p) => p.categoryId == beer.id).map((p) => p.name),
        ['Myanmar', 'Tiger', 'Heineken']);

    final sale = await Ledger.stockMap(db, Loc.sale);
    final wh = await Ledger.stockMap(db, Loc.wh);
    expect(sale[myanmar.id], 21);
    expect(wh[myanmar.id], 75);
    await db.close();
  });
}