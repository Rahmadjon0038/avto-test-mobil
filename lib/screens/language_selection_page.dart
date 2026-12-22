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

const _lsContinue = {
  AppLanguageStore.uzLatn: 'Davom etish',
  AppLanguageStore.uzCyrl: 'Давом этиш',
  AppLanguageStore.ru: 'Продолжить',
};

String _lsName(AppStrings strings, String code) {
  if (code == AppLanguageStore.uzCyrl) return strings.t('uz_cyrl');
  if (code == AppLanguageStore.ru) return strings.t('ru');
  return strings.t('uz_latn');
}

/// Til tanlash: ro'yxatdan belgilanadi. Birinchi ochilishda "Davom etish" bilan
/// tasdiqlanadi, ilova ichidagi oynada ([compact]) bosilishi bilan almashadi.
class LanguageSelectionPage extends StatefulWidget {
  const LanguageSelectionPage({
    super.key,
    required this.onSelected,
    this.compact = false,
  });

  final ValueChanged<String> onSelected;
  final bool compact;

  @override
  State<LanguageSelectionPage> createState() => _LanguageSelectionPageState();
}

class _LanguageSelectionPageState extends State<LanguageSelectionPage> {
  String _selected = AppLanguageStore.uzLatn;

  @override
  Widget build(BuildContext context) {
    return widget.compact ? _buildSheet(context) : _buildPage(context);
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
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 48, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Tilni tanlang',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: _lsText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Тилни танланг · Выберите язык',
                        style: TextStyle(fontSize: 14, color: _lsText),
                      ),
                      const SizedBox(height: 28),
                      ..._rows(
                        strings,
                        _selected,
                        (code) => setState(() => _selected = code),
                      ),
                      const Spacer(),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () => widget.onSelected(_selected),
                        style: FilledButton.styleFrom(
                          backgroundColor: _lsPrimary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(54),
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: Text(_lsContinue[_selected]!),
                      ),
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
              ..._rows(strings, strings.languageCode, widget.onSelected),
            ],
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
