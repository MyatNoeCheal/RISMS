/// Builds CSV text. Cells with a comma, quote or line break are quoted.
/// The text starts with a byte-order mark so Excel reads Burmese and other Unicode correctly.
String buildCsv(List<String> header, List<List<String>> rows) {
  String cell(String s) {
    if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  final b = StringBuffer('﻿');
  b.write('${header.map(cell).join(',')}\r\n');
  for (final r in rows) {
    b.write('${r.map(cell).join(',')}\r\n');
  }
  return b.toString();
}