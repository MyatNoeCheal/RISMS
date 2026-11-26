import 'dart:io';

import 'package:bar_inventory/core/backup/backup_core.dart';
import 'package:bar_inventory/core/db/app_database.dart';
import 'package:bar_inventory/core/errors.dart';
import 'package:bar_inventory/core/ledger/ledger.dart';
import 'package:bar_inventory/core/services/catalog_service.dart';
import 'package:bar_inventory/core/services/inventory_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('fl_backup_test'));
  tearDown(() async => dir.delete(recursive: true));

  Future<Database> open(String name) =>
      AppDatabase.open(factory: databaseFactoryFfi, path: p.join(dir.path, name));

  Future<void> expectBad(Future<void> Function() f) async {
    try {
      await f();
    } on RuleException catch (e) {
      expect(e.code, RuleCode.badBackup);
      return;
    }
    fail('expected badBackup');
  }

  test('backup of one device restores on another with the same data', () async {
    // phone A: has a product and 10 units bought
    final a = await open('a.db');
    final catA = CatalogService(a);
    final c = await catA.addCategory('Beer');
    final pid = await catA.addProduct(name: 'Tiger', categoryId: c, price: 3500);
    await InventoryService(a)
        .recordPurchase(date: DateTime(2026, 10, 1), lines: [PurchaseLine(pid, 10, 2100)]);
    final backup = p.join(dir.path, 'backup.db');
    await BackupCore.writeBackup(a, backup);
    await a.close();

    // phone B: a different, already-used database
    final b = await open('b.db');
    await CatalogService(b).addCategory('Other stuff');
    await BackupCore.validate(b, backup);
    await BackupCore.replaceWith(b, backup);

    // "restart the app" on phone B
    final b2 = await open('b.db');
    expect((await CatalogService(b2).productRows()).single.name, 'Tiger');
    expect(await Ledger.stock(b2, pid, Loc.wh), 10);
    expect((await CatalogService(b2).categoryRows()).map((r) => r.name), ['Beer']);
    await b2.close();
  });

  test('writing a backup twice to the same file works', () async {
    final a = await open('a.db');
    final path = p.join(dir.path, 'b.db');
    await BackupCore.writeBackup(a, path);
    await BackupCore.writeBackup(a, path);
    expect(await File(path).exists(), true);
    await a.close();
  });

  test('files that are not backups are refused', () async {
    final a = await open('a.db');

    final text = File(p.join(dir.path, 'notes.txt'))..writeAsStringSync('hello');
    await expectBad(() => BackupCore.validate(a, text.path));
    await expectBad(() => BackupCore.validate(a, p.join(dir.path, 'missing.db')));

    // a real SQLite file, but from some other app
    final other = await databaseFactoryFfi.openDatabase(p.join(dir.path, 'other.db'));
    await other.execute('CREATE TABLE x (id INTEGER)');
    await other.close();
    await expectBad(() => BackupCore.validate(a, p.join(dir.path, 'other.db')));

    // the app still works after a refused file (nothing stayed attached)
    expect(await CatalogService(a).productRows(), isEmpty);
    await a.close();
  });
}