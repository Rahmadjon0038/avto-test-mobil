import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../widgets/sheet_insets.dart';
import '../widgets/top_bar.dart';

const _lsBackground = Color(0xFFFFFFFF);
const _lsHandle = Color(0xFF1D4ED8);
const _lsText = Color(0xFF0B1220);
const _lsMuted = Color(0xFF334155);
const _lsPrimary = Color(0xFF1D4ED8);
const _lsBorder = Color(0xFFB6C2D9);
const _lsButtonBorder = Color(0xFFE1E7F3);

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

  /// Birinchi ochilishdagi sahifa: keyingi (kirish) sahifasi bilan bir xil ko'rinishda.
  Widget _buildPage(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: _lsBackground,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEFF4FF), Color(0xFFF9FBFF), Colors.white],
          ),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.95, -0.95),
              radius: 0.9,
              colors: [Color(0x40A9C0FF), Color(0x00A9C0FF)],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 18,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const TopBar(
                          backgroundColor: Colors.white,
                          borderColor: _lsBorder,
                          shadowColor: Color(0x14000000),
                          brandColor: _lsPrimary,
                        ),
                        const Spacer(),
                        Text(
                          strings.t('choose_language'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                            color: _lsText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Тилни танланг · Выберите язык',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.35,
                            color: _lsMuted,
                          ),
                        ),
                        const SizedBox(height: 28),
                        ..._buttons(strings),
                        const Spacer(),
                      ],
                    ),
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

/// Kirish sahifasidagi tugmalar bilan bir xil: oq, to'liq yumaloq, ingichka hoshiyali.
class _LanguageButton extends StatelessWidget {
  const _LanguageButton({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: _lsText,
        minimumSize: const Size.fromHeight(56),
        side: const BorderSide(color: _lsButtonBorder),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      child: Text(title, textAlign: TextAlign.center),
    );
  }
}
