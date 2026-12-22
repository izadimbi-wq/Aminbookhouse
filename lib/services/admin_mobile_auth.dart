import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminMobileAuth {
  static const _saltKey = 'aminbookhouse_admin_salt';
  static const _hashKey = 'aminbookhouse_admin_hash';
  static const _rounds = 120000;

  static Future<bool> configured() async {
    final p = await SharedPreferences.getInstance();
    return p.containsKey(_saltKey) && p.containsKey(_hashKey);
  }

  static Future<void> setPassword(String password) async {
    if (password.length < 10) throw ArgumentError('گذرواژه باید حداقل ۱۰ نویسه باشد.');
    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final p = await SharedPreferences.getInstance();
    await p.setString(_saltKey, base64Encode(salt));
    await p.setString(_hashKey, base64Encode(_derive(password, salt)));
  }

  static Future<bool> verify(String password) async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_saltKey);
    final h = p.getString(_hashKey);
    if (s == null || h == null) return false;
    final expected = base64Decode(h);
    final actual = _derive(password, base64Decode(s));
    if (expected.length != actual.length) return false;
    var diff = 0;
    for (var i = 0; i < expected.length; i++) { diff |= expected[i] ^ actual[i]; }
    return diff == 0;
  }

  static List<int> _derive(String password, List<int> salt) {
    final hmac = Hmac(sha256, utf8.encode(password));
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final out = List<int>.from(u);
    for (var round = 1; round < _rounds; round++) {
      u = hmac.convert(u).bytes;
      for (var i = 0; i < out.length; i++) { out[i] ^= u[i]; }
    }
    return out;
  }
}
