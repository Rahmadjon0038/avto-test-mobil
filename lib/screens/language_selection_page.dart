import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../widgets/login_hero.dart';
import '../widgets/sheet_insets.dart';

const _lsBackground = Color(0xFFFFFFFF);
const _lsHandle = Color(0xFF1D4ED8);
const _lsText = Color(0xFF0B1220);
const _lsPrimary = Color(0xFF1D4ED8);

// Har bir til o'zining to'q rangida.
const _lsBlue = [Color(0xFF2563EB), Color(0xFF1D4ED8)];
const _lsGreen = [Color(0xFF16A34A), Color(0xFF15803D)];
const _lsOrange = [Color(0xFFEA580C), Color(0xFFC2410C)];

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

  List<Widget> _cards(AppStrings strings) {
    final gap = SizedBox(height: compact ? 10 : 14);
    return [
      _LanguageCard(
        title: strings.t('uz_latn'),
        badge: 'UZ',
        colors: _lsBlue,
        onTap: () => onSelected(AppLanguageStore.uzLatn),
        compact: compact,
      ),
      gap,
      _LanguageCard(
        title: strings.t('uz_cyrl'),
        badge: 'ЎЗ',
        colors: _lsGreen,
        onTap: () => onSelected(AppLanguageStore.uzCyrl),
        compact: compact,
      ),
      gap,
      _LanguageCard(
        title: strings.t('ru'),
        badge: 'RU',
        colors: _lsOrange,
        onTap: () => onSelected(AppLanguageStore.ru),
        compact: compact,
      ),
    ];
  }

  /// Birinchi ochilishdagi sahifa: tugmalar ekranning o'rtasida, tepasida rasm va sarlavha.
  Widget _buildPage(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: _lsBackground,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Rasm tugmalar tepasida qolgan joyga moslashadi (kichik ekranda kichrayadi).
            final heroHeight = ((constraints.maxHeight - 252) / 2 - 118).clamp(
              90.0,
              250.0,
            );
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Tepa va past qism teng: tugmalar aniq o'rtada turadi.
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              LoginHero(height: heroHeight),
                              const SizedBox(height: 14),
                              Text(
                                strings.t('choose_language'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 27,
                                  fontWeight: FontWeight.w900,
                                  color: _lsText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Тилни танланг · Выберите язык',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _lsPrimary,
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                        ..._cards(strings),
                        const Expanded(child: SizedBox(height: 16)),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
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
                      ..._cards(strings),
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

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.title,
    required this.badge,
    required this.colors,
    required this.onTap,
    this.compact = false,
  });

  final String title;
  final String badge;
  final List<Color> colors;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(compact ? 18 : 22);
    final badgeSize = compact ? 46.0 : 52.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 16,
              vertical: compact ? 14 : 16,
            ),
            child: Row(
              children: [
                Container(
                  width: badgeSize,
                  height: badgeSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(compact ? 16 : 18),
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: colors.last,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: compact ? 16 : 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
