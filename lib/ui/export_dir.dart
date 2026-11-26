import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

bool get isMobile => Platform.isAndroid || Platform.isIOS;

/// A file inside the app's `exports` folder. On a PC the Downloads folder is tried first;
/// folders that cannot be created (a broken OneDrive Documents, say) are skipped.
Future<File> exportFile(String name) async {
  final candidates = <Future<Directory?> Function()>[
    if (!isMobile) getDownloadsDirectory,
    getApplicationDocumentsDirectory,
    getApplicationSupportDirectory,
  ];
  Object? lastError;
  for (final get in candidates) {
    try {
      final base = await get();
      if (base == null) continue;
      final dir = Directory(p.join(base.path, 'exports'));
      await dir.create(recursive: true);
      return File(p.join(dir.path, name));
    } catch (e) {
      lastError = e;
    }
  }
  throw lastError ?? StateError('No folder to save to');
}