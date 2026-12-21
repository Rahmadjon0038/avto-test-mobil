import 'package:flutter/material.dart';

import '../services/app_prefs.dart';

/// "Ikki bosishda tasdiqlash": birinchi bosish variantni sariq qiladi, ikkinchisi tasdiqlaydi.
/// Kalit savol va variantdan tuziladi, shuning uchun boshqa savolga o'tganda eski belgi ko'rinmaydi.
class TwoStepConfirm {
  String? _pending;

  bool isPending(String key) => AppPrefs.confirmTwice.value && _pending == key;

  /// `true` — javobni hozir belgilash kerak; `false` — faqat sariq qilindi (setState chaqiring).
  bool tap(String key) {
    if (!AppPrefs.confirmTwice.value || _pending == key) {
      _pending = null;
      return true;
    }
    _pending = key;
    return false;
  }

  void clear() => _pending = null;

  static const Color pendingBackground = Color(0xFFFACC15);
  static const Color pendingBorder = Color(0xFFEAB308);
  static const Color pendingText = Color(0xFF422006);
}
