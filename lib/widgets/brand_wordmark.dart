import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Logotip rasmi: "T" belgisi va "opshirdi.uz" yozuvi.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.fontSize = 19, this.color});

  /// Yozuv o'lchami; rasm balandligi shunga qarab olinadi.
  final double fontSize;

  /// Yozuv turadigan joyning matn rangi. Berilmasa mavzuga qaraladi.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Mavzu almashganda qayta chizilsin.
    // Och matn kerak bo'lgan (to'q) fonda oq yozuvli variant chiqadi.
    final onDark = color != null ? color!.computeLuminance() > 0.5 : AppColors.isDarkMode;
    return Image.asset(
      onDark ? 'assets/wordmark_night.png' : 'assets/wordmark_day.png',
      height: fontSize * 1.7,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Topshirdi.uz',
    );
  }
}
