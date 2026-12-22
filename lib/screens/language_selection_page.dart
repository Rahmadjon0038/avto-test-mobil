import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../widgets/sheet_insets.dart';

const _lsText = Color(0xFF0B1220);
const _lsPrimary = Color(0xFF1D4ED8);
const _lsDivider = Color(0xFFC7CFDD);
const _lsRadio = Color(0xFF475569);

const _lsCodes = [
  AppLanguageStore.uzLatn,
  AppLanguageStore.uzCyrl,
  AppLanguageStore.ru,
];

String _lsName(AppStrings strings, String code) {
  if (code == AppLanguageStore.uzCyrl) return strings.t('uz_cyrl');
  if (code == AppLanguageStore.ru) return strings.t('ru');
  return strings.t('uz_latn');
}

/// Til tanlash. Birinchi ochilishda kirish sahifasidagi tugmalar bilan bir xil uchta
/// tugma, ilova ichidagi oynada ([compact]) joriy til belgilangan ro'yxat.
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

  List<Widget> _rows(
    AppStrings strings,
    String selected,
    ValueChanged<String> onTap,
  ) {
    return [
      for (final code in _lsCodes)
        _LanguageRow(
          title: _lsName(strings, code),
          selected: code == selected,
          onTap: () => onTap(code),
        ),
    ];
  }

  Widget _buildPage(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Tilni tanlang',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: _lsText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Тилни танланг · Выберите язык',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: _lsText),
                    ),
                    const SizedBox(height: 28),
                    // Kirish sahifasidagi uchta tugma bilan bir xil ko'rinish.
                    _LanguageButton(
                      title: _lsName(strings, AppLanguageStore.uzLatn),
                      style: _LanguageButtonStyle.blue,
                      onTap: () => onSelected(AppLanguageStore.uzLatn),
                    ),
                    const SizedBox(height: 12),
                    _LanguageButton(
                      title: _lsName(strings, AppLanguageStore.uzCyrl),
                      style: _LanguageButtonStyle.black,
                      onTap: () => onSelected(AppLanguageStore.uzCyrl),
                    ),
                    const SizedBox(height: 12),
                    _LanguageButton(
                      title: _lsName(strings, AppLanguageStore.ru),
                      style: _LanguageButtonStyle.white,
                      onTap: () => onSelected(AppLanguageStore.ru),
                    ),
                  ],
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
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 10, 24, sheetBottomInset(context)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _lsPrimary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.t('choose_language'),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _lsText,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: _lsText,
                    tooltip: strings.t('close'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ..._rows(strings, strings.languageCode, onSelected),
            ],
          ),
        ),
      ),
    );
  }
}

enum _LanguageButtonStyle { blue, black, white }

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({
    required this.title,
    required this.style,
    required this.onTap,
  });

  final String title;
  final _LanguageButtonStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final blue = style == _LanguageButtonStyle.blue;
    final white = style == _LanguageButtonStyle.white;
    final radius = BorderRadius.circular(30);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          if (blue)
            const BoxShadow(
              color: Color(0x553B54D4),
              blurRadius: 20,
              offset: Offset(0, 9),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            color: white ? Colors.white : Colors.black,
            gradient: blue
                ? const LinearGradient(
                    colors: [Color(0xFF5B86F5), Color(0xFF3F5FE3)],
                  )
                : null,
            border: white ? Border.all(color: const Color(0xFFE1E7F3)) : null,
          ),
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: white ? _lsText : Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: _lsDivider)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: _lsText,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? _lsPrimary : _lsRadio,
                    width: selected ? 7 : 2,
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
