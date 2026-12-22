import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/media_urls.dart';
import '../services/app_prefs.dart';
import 'question_network_image.dart';

/// Test ekranlarining ixcham o'lchamlari — hamma test sahifalarida bir xil bo'lishi uchun.
class TestMetrics {
  const TestMetrics._();

  static const double pagePadding = 12;
  static const double headerButton = 40;
  static const double navigatorHeight = 36;
  static const double navigatorItem = 32;
  static const double cardPadding = 12;
  static const double cardRadius = 16;
  static const double optionRadius = 14;
  static const double optionGap = 7;
  static const EdgeInsets optionPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 10);
  static const double optionBadge = 24;

  /// Savol rasmi 16:9 shaklida butun kenglikni egallaydi (rasmlar shu nisbatda), shunda har qanday
  /// interfeys o'lchamida yonida bo'sh joy qolmaydi. Kichik ekranda variantlar pastga tushib
  /// ketmasligi uchun balandlik ekranning bir qismidan oshmaydi.
  static double imageHeight(BuildContext context, double width) => math
      .min(width * 9 / 16, MediaQuery.sizeOf(context).height * 0.27)
      .clamp(130.0, 320.0);
}

/// Savol matni: sozlamaga qarab chapda yoki markazda. Uslub barcha test
/// sahifalarida bir xil: juda qalin shrift uzun savolni o'qishni qiyinlashtiradi.
class QuestionText extends StatelessWidget {
  const QuestionText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppPrefs.centerQuestion,
      builder: (context, centered, _) => SizedBox(
        width: double.infinity,
        child: Text(
          text,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: TextStyle(fontSize: 16, height: 1.4, fontWeight: FontWeight.w600, color: AppColors.text),
        ),
      ),
    );
  }
}

/// Savol rasmi: to'liq ko'rinadi (qirqilmaydi), balandligi ekranga moslashadi.
class TestQuestionImage extends StatelessWidget {
  const TestQuestionImage({super.key, required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = TestMetrics.imageHeight(context, constraints.maxWidth);
        return SizedBox(
          width: double.infinity,
          height: height,
          child: imageUrl == defaultQuestionImageAsset
              ? Image.asset(imageUrl, width: double.infinity, height: height, fit: BoxFit.cover)
              : QuestionNetworkImage(rawImage: imageUrl, width: double.infinity, height: height, fit: BoxFit.contain),
        );
      },
    );
  }
}
