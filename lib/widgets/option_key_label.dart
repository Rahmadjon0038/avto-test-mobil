import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Javob varianti doirasidagi "F1", "F2" ... yozuvi.
class OptionKeyLabel extends StatelessWidget {
  const OptionKeyLabel(this.position, {super.key, this.fontSize = 10.5});

  /// Variantning ekrandagi o'rni, 0 dan boshlanadi.
  final int position;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'F${position + 1}',
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900, color: AppColors.textMuted),
        ),
      ),
    );
  }
}
