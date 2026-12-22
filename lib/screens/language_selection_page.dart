import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../widgets/sheet_insets.dart';

const _lsBackground = Color(0xFFFFFFFF);
const _lsHandle = Color(0xFF1D4ED8);
const _lsText = Color(0xFF0B1220);
const _lsPrimary = Color(0xFF1D4ED8);

class LanguageSelectionPage extends StatelessWidget {
  const LanguageSelectionPage({
    super.key,
    required this.onSelected,
    this.compact = false,
  });

  final ValueChanged<String> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return compact ? _buildSheet(context) : _buildPage(context);
  }

  List<Widget> _buttons(AppStrings strings) {
    const gap = SizedBox(height: 12);
    return [
      _LanguageButton(
        title: strings.t('uz_latn'),
        onTap: () => onSelected(AppLanguageStore.uzLatn),
      ),
      gap,
      _LanguageButton(
        title: strings.t('uz_cyrl'),
        onTap: () => onSelected(AppLanguageStore.uzCyrl),
      ),
      gap,
      _LanguageButton(
        title: strings.t('ru'),
        onTap: () => onSelected(AppLanguageStore.ru),
      ),
    ];
  }

  /// Birinchi ochilishdagi sahifa: tugmalar ekranning o'rtasida, tepasida sarlavha.
  Widget _buildPage(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: _lsBackground,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Tepa va past qism teng: tugmalar aniq o'rtada turadi.
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              strings.t('choose_language'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: _lsText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Тилни танланг · Выберите язык',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 14, color: _lsText),
                            ),
                            const SizedBox(height: 28),
                          ],
                        ),
                      ),
                      ..._buttons(strings),
                      const Expanded(child: SizedBox(height: 16)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Ilova ichidan tilni almashtirish oynasi.
  Widget _buildSheet(BuildContext context) {
    final strings = AppStrings.of(context);
    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        decoration: const BoxDecoration(
          color: _lsBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 10, 0),
              child: Row(
                children: [
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: _lsText,
                    tooltip: strings.t('close'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    sheetBottomInset(context),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: _lsHandle,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._buttons(strings),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: _lsPrimary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      child: Text(title, textAlign: TextAlign.center),
    );
  }
}
