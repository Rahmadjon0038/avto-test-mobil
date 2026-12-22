import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../l10n/app_strings.dart';
import '../services/app_prefs.dart';

/// Butun ilovani bir xil nisbatda kichraytiradi yoki kattalashtiradi: matn, tugma, rasm va
/// oraliqlar birga o'zgaradi. Ichkaridagi `MediaQuery` virtual (bo'lingan) o'lchamni ko'radi.
class UiScale extends StatelessWidget {
  const UiScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: AppPrefs.uiScale,
      builder: (context, scale, _) {
        final media = MediaQuery.of(context);
        final size = media.size / scale;
        // Daraxt tuzilishi o'lchamdan qat'i nazar bir xil: aks holda o'lcham o'zgarganda
        // ochiq sahifalar qaytadan yaratilib, test holati yo'qoladi.
        return FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: MediaQuery(
              data: media.copyWith(
                size: size,
                devicePixelRatio: media.devicePixelRatio * scale,
                padding: media.padding / scale,
                viewPadding: media.viewPadding / scale,
                viewInsets: media.viewInsets / scale,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// "Interfeys o'lchami" tanlagichi: sozlamalar va profil oynasida ishlatiladi.
class UiScalePicker extends StatelessWidget {
  const UiScalePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    Theme.of(context); // const holda ishlatiladi: mavzu almashsa ranglar yangilansin.
    final labels = <String>[
      strings.t('size_small'),
      strings.t('size_compact'),
      strings.t('size_normal'),
      strings.t('size_large'),
    ];
    return ValueListenableBuilder<double>(
      valueListenable: AppPrefs.uiScale,
      builder: (context, scale, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.t('ui_size_title'),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < AppPrefs.scales.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _ScaleOption(
                      label: labels[i],
                      letterSize: 12.0 + i * 3,
                      selected: AppPrefs.scales[i] == scale,
                      onTap: () => AppPrefs.setUiScale(AppPrefs.scales[i]),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ScaleOption extends StatelessWidget {
  const _ScaleOption({
    required this.label,
    required this.letterSize,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double letterSize;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textMuted;
    return Material(
      color: selected ? AppColors.surfaceTint : AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? AppColors.primary : AppColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 26,
                child: Center(
                  child: Text(
                    'A',
                    style: TextStyle(fontSize: letterSize, height: 1, fontWeight: FontWeight.w900, color: color),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: color),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
