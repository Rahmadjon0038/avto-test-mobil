import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../widgets/brand_wordmark.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFDFDFD), Color(0xFFE8EEF8)],
          ),
        ),
        child: const Center(
          // Fon har doim och, shuning uchun yozuv rangi ham doimiy.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image(image: AssetImage('assets/logo.png'), width: 140, height: 140),
              SizedBox(height: 16),
              BrandWordmark(fontSize: 32, color: Color(0xFF0B1530), withMark: false),
            ],
          ),
        ),
      ),
    );
  }
}
