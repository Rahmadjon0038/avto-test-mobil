import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

/// Til yonidagi davlat bayrog'i. Rasm fayli yoki emoji ishlatilmaydi, shuning uchun
/// iOS va Androidda bir xil va tiniq chiqadi.
class LanguageFlag extends StatelessWidget {
  const LanguageFlag(this.code, {super.key, this.width = 36});

  final String code;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 2 / 3;
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: const Color(0xFF94A3B8), width: 0.8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: CustomPaint(
            painter: code == AppLanguageStore.ru
                ? const _RussiaFlag()
                : const _UzbekistanFlag(),
          ),
        ),
      ),
    );
  }
}

/// Navbardagi til tugmasi: tanlangan tilning bayrog‘i.
class LanguageFlagButton extends StatelessWidget {
  const LanguageFlagButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.of(context).t('choose_language'),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 36,
          height: 34,
          child: Center(
            child: LanguageFlag(AppLanguageScope.of(context).languageCode, width: 28),
          ),
        ),
      ),
    );
  }
}

class _RussiaFlag extends CustomPainter {
  const _RussiaFlag();

  @override
  void paint(Canvas canvas, Size size) {
    const colors = [Color(0xFFFFFFFF), Color(0xFF0039A6), Color(0xFFD52B1E)];
    final stripe = size.height / 3;
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, stripe * i, size.width, size.height - stripe * i),
        Paint()..color = colors[i],
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _UzbekistanFlag extends CustomPainter {
  const _UzbekistanFlag();

  static const _blue = Color(0xFF0099B5);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    void band(double top, double bottom, Color color) => canvas.drawRect(
      Rect.fromLTRB(0, h * top, w, h * bottom),
      Paint()..color = color,
    );
    band(0, 0.32, _blue);
    band(0.32, 0.35, const Color(0xFFCE1126));
    band(0.35, 0.65, const Color(0xFFFFFFFF));
    band(0.65, 0.68, const Color(0xFFCE1126));
    band(0.68, 1, const Color(0xFF1EB53A));

    final white = Paint()..color = const Color(0xFFFFFFFF);
    // Yarim oy: oq doira ustidan ko'k doira.
    final moon = Offset(w * 0.15, h * 0.16);
    canvas.drawCircle(moon, h * 0.11, white);
    canvas.drawCircle(
      moon.translate(h * 0.055, 0),
      h * 0.095,
      Paint()..color = _blue,
    );
    // 12 yulduz: 3, 4 va 5 tadan uch qator.
    for (var row = 0; row < 3; row++) {
      for (var i = 0; i < 3 + row; i++) {
        canvas.drawCircle(
          Offset(w * (0.55 - i * 0.065), h * (0.07 + row * 0.09)),
          h * 0.025,
          white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
