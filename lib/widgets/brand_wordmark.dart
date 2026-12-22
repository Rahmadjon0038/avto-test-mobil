import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Logotip: yo'l belgisi va yonida "Topshirdi.uz" (".uz" ko'k).
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.fontSize = 19, this.color, this.withMark = true});

  static const blue = Color(0xFF1565FF);

  final double fontSize;

  /// Berilmasa mavzuga mos matn rangi olinadi.
  final Color? color;

  /// Yozuv oldida yo'l belgisi ham chiqadi.
  final bool withMark;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Mavzu almashganda qayta chizilsin.
    final text = Text.rich(
      const TextSpan(
        text: 'Topshirdi',
        children: [TextSpan(text: '.uz', style: TextStyle(color: blue))],
      ),
      maxLines: 1,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        height: 1.15,
        letterSpacing: -fontSize * 0.03,
        color: color ?? AppColors.text,
      ),
    );
    if (!withMark) return text;

    final mark = fontSize * 1.45;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/logo.png',
          width: mark,
          height: mark,
          // Kichik o'lchamda ham chetlari silliq chiqsin.
          filterQuality: FilterQuality.medium,
          cacheWidth: (mark * 4).round(),
          excludeFromSemantics: true,
        ),
        SizedBox(width: fontSize * 0.3),
        text,
      ],
    );
  }
}
