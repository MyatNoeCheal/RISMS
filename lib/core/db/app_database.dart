import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common/sqlite_api.dart';
import 'package:path/path.dart' as p;

import 'schema.dart';

/// Opens (and creates) the SQLite file on the device.
/// Tests pass a different [DatabaseFactory] (sqflite_common_ffi) and `inMemoryDatabasePath`.
class AppDatabase {
  /// Adds a column unless the table already has it (a table made by the current definitions
  /// already contains every new column).
  static Future<void> _addColumn(Database db, String table, String column, String definition) async {
    final cols = await db.rawQuery('PRAGMA table_info($table)');
    if (cols.any((c) => c['name'] == column)) return;
    await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
  }


  /// Older databases have CHECK lists that do not know the Staff, Juice and Pounded places.
  /// SQLite cannot change a CHECK, so such a table is rebuilt with the same rows (the usual
  /// create-copy-drop-rename steps, with foreign keys off so nothing cascades).
  static Future<void> _relaxChecks(Database db) async {
    for (final table in ['k_ledger', 'k_menu']) {
      final r = await db.rawQuery(
          "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?", [table]);
      if (r.isEmpty || (r.first['sql'] as String).contains("'pounded'")) continue;
      final all = [...kitchenStatements, ...kitchenSalesStatements];
      final create = all.firstWhere((s) => s.contains('CREATE TABLE $table ('));
      final indexes = all.where((s) => s.contains('INDEX') && s.contains('ON $table('));
      final cols = [
        for (final c in await db.rawQuery('PRAGMA table_info($table)')) c['name'] as String
      ].join(', ');
      await db.execute('PRAGMA foreign_keys = OFF');
      try {
        await db.transaction((tx) async {
          await tx.execute(create.replaceFirst('CREATE TABLE $table (', 'CREATE TABLE ${table}_new ('));
          await tx.execute('INSERT INTO ${table}_new ($cols) SELECT $cols FROM $table');
          await tx.execute('DROP TABLE $table');
          await tx.execute('ALTER TABLE ${table}_new RENAME TO $table');
          for (final sql in indexes) {
            await tx.execute(sql);
          }
        });
      } finally {
        await db.execute('PRAGMA foreign_keys = ON');
      }
    }
  }

  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? sqflite.databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), 'bar_inventory.db');
    return f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
                'ALTER TABLE products ADD COLUMN sell_price INTEGER NOT NULL DEFAULT 0');
          }
          if (oldVersion < 3) {
            for (final sql in kitchenStatements) {
              await db.execute(sql);
            }
          }
          if (oldVersion < 4) {
            for (final sql in kitchenSalesStatements) {
              await db.execute(sql);
            }
          }
          if (oldVersion < 5) {
            for (final sql in kitchenStaffStatements) {
              await db.execute(sql);
            }
          }
          if (oldVersion < 6) {
            // Version 6: shared items, packing price, eat in / take away. Databases from
            // before version 3 / 4 just created these tables with the new columns above.
            if (oldVersion >= 3) {
              await _addColumn(db, 'k_items', 'general', 'INTEGER NOT NULL DEFAULT 0');
            }
            if (oldVersion >= 4) {
              await _addColumn(db, 'k_menu', 'packing_price', 'INTEGER NOT NULL DEFAULT 0');
              await _addColumn(db, 'k_sales', 'order_type', "TEXT NOT NULL DEFAULT 'eat'");
              await _addColumn(db, 'k_sale_items', 'packing_price', 'INTEGER NOT NULL DEFAULT 0');
            }
          }
          if (oldVersion < 8 && oldVersion >= 3) {
            // Version 8: item groups (wet, dry, juice, vegetable).
            await _addColumn(db, 'k_items', 'grp', 'TEXT');
          }
        },
        onOpen: _relaxChecks,
        onCreate: (db, _) async {
          for (final sql in createStatements) {
            await db.execute(sql);
          }
        },
      ),
    );
  }
}