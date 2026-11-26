import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sqflite_common/sqlite_api.dart';

import 'core/services/pin_service.dart';

/// Which department the screens show. [wh] is the Main WH that feeds Kitchen, BBQ and Staff.
enum AppMode { bar, kitchen, bbq, staff, wh, juice, pounded }

/// Options that the whole app reacts to: the language and whether the PIN lock is on.
/// Created once in main() so the values survive rebuilds.
class AppSettings {
  final Database db;
  AppSettings(this.db);

  /// null = follow the device language
  final ValueNotifier<Locale?> locale = ValueNotifier(null);
  final ValueNotifier<bool> pinEnabled = ValueNotifier(false);

  final ValueNotifier<AppMode> mode = ValueNotifier(AppMode.bar);

  /// Incremented when the owner taps "Lock now".
  final ValueNotifier<int> lockRequests = ValueNotifier(0);

  Future<void> load() async {
    final rows = await db.query('settings', where: "key = 'locale'");
    if (rows.isNotEmpty) locale.value = Locale(rows.first['value'] as String);
    pinEnabled.value = await PinService(db).hasPin();
    final m = await db.query('settings', where: "key = 'mode'");
    if (m.isNotEmpty) {
      mode.value = AppMode.values.firstWhere((x) => x.name == m.first['value'], orElse: () => AppMode.bar);
    }
  }

  Future<void> setLocale(String languageCode) async {
    await db.insert('settings', {'key': 'locale', 'value': languageCode},
        conflictAlgorithm: ConflictAlgorithm.replace);
    locale.value = Locale(languageCode);
  }

  Future<void> setMode(AppMode m) async {
    mode.value = m;
    await db.insert('settings', {'key': 'mode', 'value': m.name},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  void lockNow() => lockRequests.value++;
}