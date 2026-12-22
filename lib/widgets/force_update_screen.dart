import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';

/// Majburiy yangilash oynasi: butun ilova ustida turadi va yopilmaydi.
///
/// Dialog emas, chunki dialogni orqaga tugmasi, sahifalar almashishi yoki
/// "Yangilash" bosilgandan keyin do'kondan qaytish yopib yuborar edi.
class ForceUpdateScreen extends StatefulWidget {
  const ForceUpdateScreen({
    super.key,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.storeUrl,
  });

  final String title;
  final String message;
  final String actionLabel;
  final String storeUrl;

  @override
  State<ForceUpdateScreen> createState() => _ForceUpdateScreenState();
}

class _ForceUpdateScreenState extends State<ForceUpdateScreen> {
  @override
  void initState() {
    super.initState();
    // Ostidagi sahifada ochiq qolgan klaviatura oynani to'smasin.
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> _openStore() async {
    final url = Uri.tryParse(widget.storeUrl);
    if (url == null) return;
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return BlockSemantics(
      child: Stack(
        children: [
          const ModalBarrier(dismissible: false, color: Color(0xB3000000)),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceTint,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Icon(
                                Icons.system_update_alt_rounded,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.title,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          widget.message,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _openStore,
                            child: Text(widget.actionLabel),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
