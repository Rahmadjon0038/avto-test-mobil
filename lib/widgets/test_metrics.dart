import 'package:flutter/material.dart';

import '../core/media_urls.dart';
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

  /// Savol rasmi balandligi ekranga moslashadi: kichik telefonda variantlar pastga tushib ketmasin.
  static double imageHeight(BuildContext context) =>
      (MediaQuery.of(context).size.height * 0.22).clamp(130.0, 210.0);
}

/// Savol rasmi: to'liq ko'rinadi (qirqilmaydi), balandligi ekranga moslashadi.
class TestQuestionImage extends StatelessWidget {
  const TestQuestionImage({super.key, required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final height = TestMetrics.imageHeight(context);
    return SizedBox(
      width: double.infinity,
      height: height,
      child: imageUrl == defaultQuestionImageAsset
          ? Image.asset(imageUrl, width: double.infinity, height: height, fit: BoxFit.cover)
          : QuestionNetworkImage(rawImage: imageUrl, width: double.infinity, height: height, fit: BoxFit.contain),
    );
  }
}
