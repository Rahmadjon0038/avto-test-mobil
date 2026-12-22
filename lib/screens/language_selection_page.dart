import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../widgets/language_flag.dart';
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
          code: code,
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
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: _lsText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Тилни танланг · Выберите язык',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, color: _lsText),
                    ),
                    const SizedBox(height: 28),
                    _LanguageButton(
                      title: _lsName(strings, AppLanguageStore.uzLatn),
                      onTap: () => onSelected(AppLanguageStore.uzLatn),
                    ),
                    const SizedBox(height: 12),
                    _LanguageButton(
                      title: _lsName(strings, AppLanguageStore.uzCyrl),
                      onTap: () => onSelected(AppLanguageStore.uzCyrl),
                    ),
                    const SizedBox(height: 12),
                    _LanguageButton(
                      title: _lsName(strings, AppLanguageStore.ru),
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

/// Shakli kirish sahifasidagi tugmalardek, rangi uchalasida bir xil.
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
        minimumSize: const Size.fromHeight(58),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      child: Text(title, textAlign: TextAlign.center),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.code,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String code;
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
              LanguageFlag(code),
              const SizedBox(width: 12),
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
