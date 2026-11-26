import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:sqflite_common/sqlite_api.dart';

import '../errors.dart';

/// Device lock. The owner sets a PIN once; the app asks for it on start.
/// The PIN is stored as salted SHA-256 (never in plain text).
class PinService {
  final Database db;
  const PinService(this.db);

  Future<String?> _get(String key) async {
    final r = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    return r.isEmpty ? null : r.first['value'] as String;
  }

  Future<void> _set(String key, String value) => db.insert(
      'settings', {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace);

  Future<bool> hasPin() async => (await _get('pin_hash')) != null;

  String _hash(String salt, String pin) => sha256.convert(utf8.encode('$salt:$pin')).toString();

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4,8}$').hasMatch(pin)) throw const RuleException(RuleCode.pinTooShort);
    final rnd = Random.secure();
    final salt = base64Url.encode(List<int>.generate(16, (_) => rnd.nextInt(256)));
    await _set('pin_salt', salt);
    await _set('pin_hash', _hash(salt, pin));
  }

  Future<bool> verify(String pin) async {
    final salt = await _get('pin_salt');
    final hash = await _get('pin_hash');
    if (salt == null || hash == null) return true; // no PIN set yet
    return _hash(salt, pin) == hash;
  }

  /// Change the PIN: the old one must be right.
  Future<void> changePin(String oldPin, String newPin) async {
    if (!await verify(oldPin)) throw const RuleException(RuleCode.wrongPin);
    await setPin(newPin);
  }

  /// Turn the lock off. The current PIN must be right.
  Future<void> removePin(String pin) async {
    if (!await verify(pin)) throw const RuleException(RuleCode.wrongPin);
    await db.delete('settings', where: "key IN ('pin_hash','pin_salt')");
  }
}