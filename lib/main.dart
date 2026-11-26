import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_scope.dart';
import 'app_settings.dart';
import 'core/db/app_database.dart';
import 'core/seed/demo_data.dart';
import 'l10n/app_localizations.dart';
import 'ui/app_shell.dart';
import 'ui/lock_gate.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Database db;
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    // Desktop uses SQLite through FFI; Android/iOS use the built-in sqflite plugin.
    sqfliteFfiInit();
    final dir = await getApplicationSupportDirectory();
    db = await AppDatabase.open(
        factory: databaseFactoryFfi, path: p.join(dir.path, 'bar_inventory.db'));
  } else {
    db = await AppDatabase.open(); // creates the SQLite file on first run
  }
  // Sample data for development builds only (a release build starts empty).
  if (kDebugMode) await loadDemoDataIfEmpty(db);
  final settings = AppSettings(db);
  await settings.load();
  runApp(BarApp(db: db, settings: settings));
}

class BarApp extends StatelessWidget {
  final Database db;
  final AppSettings settings;
  const BarApp({super.key, required this.db, required this.settings});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      db: db,
      settings: settings,
      child: ValueListenableBuilder<Locale?>(
        valueListenable: settings.locale,
        builder: (context, locale, _) => MaterialApp(
          onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
          theme: AppTheme.light(),
          locale: locale, // null = follow the device
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales, // en, my
          home: LockGate(settings: settings, child: const AppShell()),
        ),
      ),
    );
  }
}