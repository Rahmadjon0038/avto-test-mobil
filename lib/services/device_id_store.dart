import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Qurilmani sanash uchun bir marta yaratiladigan tasodifiy ID (telefon raqami yoki
/// apparat ID si emas). Sessiyadan alohida saqlanadi: chiqib ketilsa ham o'zgarmaydi.
class DeviceIdStore {
  static const String _key = 'device_id';

  static Future<String> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved != null && saved.isNotEmpty) return saved;
    final random = Random.secure();
    final id = List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await prefs.setString(_key, id);
    return id;
  }
}
