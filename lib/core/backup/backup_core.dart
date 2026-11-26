import 'dart:io';

import 'package:sqflite_common/sqlite_api.dart';

import '../db/schema.dart';
import '../errors.dart';

/// Backup and restore of the whole database file. No screens in here.
class BackupCore {
  static const _tables = ['settings', 'products', 'stock_ledger', 'sales', 'purchases'];

  /// Writes a consistent copy of [db] to [toPath] (an existing file there is replaced).
  static Future<void> writeBackup(Database db, String toPath) async {
    final out = File(toPath);
    if (await out.exists()) await out.delete();
    try {
      // clean, compact copy (needs SQLite 3.27+)
      await db.execute('VACUUM INTO ?', [toPath]);
    } catch (_) {
      if (await out.exists()) await out.delete();
      // older phones: copy the file itself
      await File(db.path).copy(toPath);
    }
  }

  /// Throws [RuleCode.badBackup] unless [path] is a SQLite file of this app, not newer than
  /// this version of the app.
  static Future<void> validate(Database db, String path) async {
    final f = File(path);
    if (!await f.exists()) throw const RuleException(RuleCode.badBackup);
    final head = await f.openRead(0, 16).fold<List<int>>([], (a, b) => a..addAll(b));
    if (String.fromCharCodes(head) != 'SQLite format 3\u0000') {
      throw const RuleException(RuleCode.badBackup);
    }
    var attached = false;
    try {
      await db.execute('ATTACH DATABASE ? AS bk', [path]);
      attached = true;
      final names = {
        for (final r in await db.rawQuery("SELECT name FROM bk.sqlite_master WHERE type = 'table'"))
          r['name'] as String,
      };
      if (!_tables.every(names.contains)) throw const RuleException(RuleCode.badBackup);
      final v = (await db.rawQuery('PRAGMA bk.user_version')).first.values.first as int;
      if (v > schemaVersion) throw const RuleException(RuleCode.badBackup);
    } on RuleException {
      rethrow;
    } catch (_) {
      throw const RuleException(RuleCode.badBackup);
    } finally {
      if (attached) {
        try {
          await db.execute('DETACH DATABASE bk');
        } catch (_) {}
      }
    }
  }

  /// Replaces the database file with [backupPath]. [db] is closed, so the app must be
  /// restarted afterwards. Call [validate] and keep a safety copy before this.
  static Future<void> replaceWith(Database db, String backupPath) async {
    final target = db.path;
    await db.close();
    for (final extra in ['-wal', '-shm', '-journal']) {
      final f = File('$target$extra');
      if (await f.exists()) await f.delete();
    }
    await File(backupPath).copy(target);
  }
}