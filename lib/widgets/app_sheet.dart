import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import 'sheet_insets.dart';

/// Pastdan chiqadigan oynaning umumiy ko'rinishi: tutqich, klaviatura va pastki panel uchun
/// joy, sig'masa aylantirish. [dismissible] false bo'lsa, oyna faqat ichidagi amal bilan yopiladi.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      Theme.of(sheetContext); // Mavzu almashsa, ochiq oyna ham qayta chizilsin.
      final keyboard = MediaQuery.viewInsetsOf(sheetContext).bottom;
      final bottomInset = keyboard > 0 ? 16.0 : sheetBottomInset(sheetContext);
      return PopScope(
        canPop: dismissible,
        child: Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(18, 14, 18, bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (dismissible) ...[
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  builder(sheetContext),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
