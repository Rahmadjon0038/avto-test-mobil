import 'package:flutter/material.dart';

class AppColors {
  static bool _darkMode = false;

  static void setDarkMode(bool value) {
    _darkMode = value;
  }

  static bool get isDarkMode => _darkMode;

  // Yorug' fonda to'qroq ko'k aniq o'qiladi, qorong'ida esa yorqinrog'i ko'rinadi.
  static Color get primary =>
      _darkMode ? const Color(0xFF2F6DFF) : const Color(0xFF1D4ED8);
  static Color get primaryPressed => const Color(0xFF1E40AF);
  static Color get background =>
      _darkMode ? const Color(0xFF0B1220) : const Color(0xFFE8EEF8);
  static Color get surface =>
      _darkMode ? const Color(0xFF121A2A) : const Color(0xFFFFFFFF);
  static Color get surfaceSoft =>
      _darkMode ? const Color(0xFF182235) : const Color(0xFFF4F7FD);
  static Color get surfaceTint =>
      _darkMode ? const Color(0xFF16253F) : const Color(0xFFDBE7FF);
  static Color get border =>
      _darkMode ? const Color(0xFF3A4B6E) : const Color(0xFFB6C2D9);
  static Color get text =>
      _darkMode ? const Color(0xFFF3F6FB) : const Color(0xFF0B1220);
  static Color get textMuted =>
      _darkMode ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
  static Color get textSoft =>
      _darkMode ? const Color(0xFFA3AEC2) : const Color(0xFF64748B);
  static Color get success => const Color(0xFF16A34A);
  static Color get violet => const Color(0xFF7C3AED);
  static Color get danger => const Color(0xFFDC2626);
  static Color get shadow =>
      _darkMode ? const Color(0x66000000) : const Color(0x14000000);
}
