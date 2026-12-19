import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Pastdan chiqadigan oynaning pastki bo'shlig'i: telefonning navigatsiya paneli (yoki
/// home chizig'i) balandligi + oraliq. Aks holda oxirgi tugma panel ostida qolib ketadi.
/// `MediaQuery.removePadding` dan yuqoridagi `context` berilishi kerak.
double sheetBottomInset(BuildContext context) =>
    math.max(MediaQuery.paddingOf(context).bottom + 12, 24);
