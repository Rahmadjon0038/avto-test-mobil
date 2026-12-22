import 'package:flutter/material.dart';

import '../core/app_colors.dart';

class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    this.leading,
    this.trailing,
    this.backgroundColor,
    this.borderColor,
    this.shadowColor,
    this.brandColor,
  });

  final Widget? leading;
  final Widget? trailing;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? shadowColor;
  final Color? brandColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColors.surface,
          borderRadius: BorderRadius.all(Radius.circular(18)),
          border: Border.fromBorderSide(
            BorderSide(
              color:
                  borderColor ?? AppColors.border.withValues(alpha: 0.85),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: shadowColor ?? AppColors.shadow,
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(
            children: [
              if (leading case final Widget widget) ...[
                widget,
                const SizedBox(width: 10),
              ],
              // Katta o'lchamda yoki uzun tarjimada joy qolmasa, logotip biroz kichrayadi.
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _BrandMark(color: brandColor ?? AppColors.primary),
                  ),
                ),
              ),
              if (trailing case final Widget widget) ...[
                const SizedBox(width: 8),
                widget,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Navbardagi kvadrat tugma (bosh sahifadagi tugmalar bilan bir xil o'lchamda).
class TopBarButton extends StatelessWidget {
  const TopBarButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color,
    this.iconColor = Colors.white,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  final Color iconColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: color ?? AppColors.primary,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 42,
          height: 32,
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
    final label = tooltip;
    return label == null ? button : Semantics(label: label, button: true, child: button);
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/logo.png',
          width: 24,
          height: 24,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 8),
        Text.rich(
          TextSpan(
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.0,
              letterSpacing: -0.3,
              fontStyle: FontStyle.italic,
            ),
            children: [
              TextSpan(
                text: 'Topshirdi',
                style: TextStyle(color: color),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
