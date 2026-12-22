import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Yozuvli logotip: "Topshirdi" matn rangida, ".uz" ko'k.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.fontSize = 19, this.color});

  static const blue = Color(0xFF1565FF);

  final double fontSize;

  /// Berilmasa mavzuga mos matn rangi olinadi.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Mavzu almashganda qayta chizilsin.
    return Text.rich(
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
  }
}
