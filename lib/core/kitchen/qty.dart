/// Kitchen quantities are whole thousandths: 2.5 is stored as 2500.

/// "12", "12.5", "0.125", "1,200.5" -> thousandths. null when empty or not a number
/// (more than 3 decimals is not accepted).
int? parseMilli(String text) {
  final t = text.replaceAll(',', '').trim();
  if (t.isEmpty) return null;
  final m = RegExp(r'^(\d+)(?:\.(\d{1,3}))?$').firstMatch(t);
  if (m == null) return null;
  final whole = int.parse(m.group(1)!);
  final frac = int.parse((m.group(2) ?? '0').padRight(3, '0'));
  return whole * 1000 + frac;
}

String _group(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// 1234500 -> "1,234.5", 2000 -> "2", -250 -> "-0.25"
String fmtMilli(int milli) {
  final a = milli.abs();
  var s = _group(a ~/ 1000);
  final frac = a % 1000;
  if (frac != 0) {
    s = '$s.${frac.toString().padLeft(3, '0').replaceAll(RegExp(r'0+$'), '')}';
  }
  return milli < 0 ? '-$s' : s;
}

/// Plain text for an input box: 2500 -> "2.5" (no thousands commas).
String editMilli(int milli) => fmtMilli(milli).replaceAll(',', '');

/// Buying-unit quantity -> stock-unit quantity, rounded to the nearest thousandth.
int toUseMilli(int buyQtyMilli, int factorMilli) => (buyQtyMilli * factorMilli + 500) ~/ 1000;

/// Money (whole Ks) for a quantity in thousandths at a price per unit.
int lineTotal(int qtyMilli, int unitPrice) => (qtyMilli * unitPrice + 500) ~/ 1000;