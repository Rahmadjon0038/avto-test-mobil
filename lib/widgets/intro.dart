import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Ochilish animatsiyasi bilan bosh sahifa o'rtasidagi bog'lanish.
class Intro {
  /// Navbardagi logotip joyi: animatsiyadagi logotip aynan shu yerga uchib boradi.
  static final GlobalKey logoKey = GlobalKey(debugLabel: 'navbarLogo');

  /// Bosh sahifa qanchalik ochilgani: 0 — hali ko'rinmaydi, 1 — to'liq.
  static final ValueNotifier<double> progress = ValueNotifier<double>(1);
}

/// Logotip joyiga qo'ngach bosh sahifa qismlari birin-ketin chiqadi.
class IntroReveal extends StatelessWidget {
  const IntroReveal({super.key, required this.order, required this.child, this.rise = 28});

  /// Navbat: kichigi oldin chiqadi.
  final int order;

  /// Qancha pastdan ko'tarilib keladi.
  final double rise;

  final Widget child;

  /// Ro'yxatdagi har bir qismga navbat beradi (oraliq bo'shliqlardan tashqari).
  static List<Widget> stagger(int from, List<Widget> children) {
    var order = from;
    return [
      for (final child in children)
        child is SizedBox ? child : IntroReveal(order: order++, child: child),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: Intro.progress,
      child: child,
      builder: (context, progress, child) {
        final start = math.min(order * 0.06, 0.55);
        final t = Curves.easeOutCubic.transform(((progress - start) / 0.45).clamp(0.0, 1.0));
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, rise * (1 - t)), child: child),
        );
      },
    );
  }
}
