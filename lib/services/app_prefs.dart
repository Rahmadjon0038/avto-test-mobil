import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Butun ilovaga ta'sir qiladigan sozlamalar. Ekranlar `ValueNotifier`larni tinglaydi,
/// shuning uchun o'zgarish darhol ko'rinadi.
class AppPrefs {
  const AppPrefs._();

  static const String _scaleKey = 'ui_scale_v1';
  static const String _confirmTwiceKey = 'question_page_confirm_twice';
  static const String _shuffleOptionsKey = 'question_page_shuffle_options';
  static const String _centerQuestionKey = 'question_page_center_question';

  /// Interfeys o'lchami. Standart — 1.0 ("Oddiy"); foydalanuvchi sozlamalardan o'zgartiradi.
  static const List<double> scales = <double>[0.8, 0.9, 1.0, 1.1];
  static const double defaultScale = 1.0;

  static final ValueNotifier<double> uiScale = ValueNotifier<double>(defaultScale);

  /// Javob birinchi bosishda sariq bo'ladi, ikkinchi bosishda belgilanadi.
  static final ValueNotifier<bool> confirmTwice = ValueNotifier<bool>(false);

  /// Javob variantlari har safar boshqa tartibda chiqadi.
  static final ValueNotifier<bool> shuffleOptions = ValueNotifier<bool>(false);

  /// Savol matni markazda (standart holatda chapda).
  static final ValueNotifier<bool> centerQuestion = ValueNotifier<bool>(false);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final scale = prefs.getDouble(_scaleKey);
    uiScale.value = scales.contains(scale) ? scale! : defaultScale;
    confirmTwice.value = prefs.getBool(_confirmTwiceKey) ?? false;
    shuffleOptions.value = prefs.getBool(_shuffleOptionsKey) ?? false;
    centerQuestion.value = prefs.getBool(_centerQuestionKey) ?? false;
  }

  static Future<void> setUiScale(double value) async {
    uiScale.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_scaleKey, value);
  }

  static Future<void> setConfirmTwice(bool value) async {
    confirmTwice.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_confirmTwiceKey, value);
  }

  static Future<void> setShuffleOptions(bool value) async {
    shuffleOptions.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_shuffleOptionsKey, value);
  }

  static Future<void> setCenterQuestion(bool value) async {
    centerQuestion.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_centerQuestionKey, value);
  }
}
