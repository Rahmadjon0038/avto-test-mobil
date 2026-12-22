import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';
import '../../l10n/app_strings.dart';

/// Nazariya bo'limlarining ma'lumotlari `assets/theory/` ichida — internetsiz ishlaydi.
/// Fayllar saytdan `tool/sync_theory.js` orqali ko'chiriladi.
class TheoryData {
  const TheoryData._();

  static Map<String, dynamic> _strings = <String, dynamic>{};
  static final Map<String, Future<Map<String, dynamic>>> _cache = <String, Future<Map<String, dynamic>>>{};

  static Future<void> loadStrings() async {
    _strings = await load('strings');
  }

  static Future<Map<String, dynamic>> load(String name) {
    return _cache[name] ??= rootBundle
        .loadString('assets/theory/$name.json')
        .then((raw) => jsonDecode(raw) as Map<String, dynamic>);
  }

  static String get lang {
    final code = AppLanguageStore.currentCode;
    return code.isEmpty ? AppLanguageStore.uzLatn : code;
  }
}

/// Saytdagi matn: `tr('fines.count', {'n': 5})`.
String tr(String key, [Map<String, Object> vars = const <String, Object>{}]) {
  final table = TheoryData._strings[TheoryData.lang] ?? TheoryData._strings[AppLanguageStore.uzLatn];
  var value = (table is Map ? table[key] : null)?.toString() ?? key;
  vars.forEach((name, replacement) => value = value.replaceAll('{$name}', '$replacement'));
  return value;
}

/// `{uz_latn, uz_cyrl, ru}` obyektidan joriy tildagi matn.
String pick(dynamic i18n) {
  if (i18n is! Map) return '';
  return (i18n[TheoryData.lang] ?? i18n[AppLanguageStore.uzLatn] ?? '').toString();
}

List<Map<String, dynamic>> maps(dynamic value) =>
    value is List ? value.whereType<Map>().map(Map<String, dynamic>.from).toList() : const <Map<String, dynamic>>[];

String normalizeSearch(String value) =>
    value.toLowerCase().replaceAll(RegExp('[‘’ʻʼ`´\'"«»“”]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

String signAsset(String name) => 'assets/signs/$name.webp';

class TheoryScaffold extends StatelessWidget {
  const TheoryScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions = const <Widget>[],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    AppStrings.of(context); // til o'zgarsa qayta chizilsin
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Row(
                children: [
                  RoundIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text),
                        ),
                        // Tugmalar ko'p bo'lib joy qolmasa, kichik sarlavha yashiriladi.
                        if (subtitle != null && actions.length < 3)
                          Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                      ],
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.onTap, this.tooltip, this.active = false});

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: active ? AppColors.primary : AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            icon,
            size: 20,
            color: active ? Colors.white : (onTap == null ? AppColors.textSoft : AppColors.text),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class TheorySearchField extends StatefulWidget {
  const TheorySearchField({super.key, required this.hint, required this.onChanged, this.autofocus = false});

  final String hint;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  State<TheorySearchField> createState() => _TheorySearchFieldState();
}

class _TheorySearchFieldState extends State<TheorySearchField> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(String value) {
    setState(() {});
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: AppColors.border.withValues(alpha: 0.7)),
    );
    return TextField(
      controller: _controller,
      autofocus: widget.autofocus,
      onChanged: _changed,
      textInputAction: TextInputAction.search,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      style: TextStyle(fontSize: 14, color: AppColors.text),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        hintText: widget.hint,
        hintStyle: TextStyle(fontSize: 13.5, color: AppColors.textSoft),
        prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.textSoft),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  _controller.clear();
                  _changed('');
                },
              ),
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: BorderSide(color: AppColors.primary)),
      ),
    );
  }
}

class TheoryChip extends StatelessWidget {
  const TheoryChip({super.key, required this.label, required this.selected, required this.onTap, this.icon});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : AppColors.text;
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 15, color: color), const SizedBox(width: 5)],
              Flexible(
                child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gorizontal suriladigan chiplar qatori.
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (final child in children) Padding(padding: const EdgeInsets.only(right: 6), child: child),
        ],
      ),
    );
  }
}

BoxDecoration theoryCard({Color? color, Color? border}) => BoxDecoration(
  color: color ?? AppColors.surface,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: border ?? AppColors.border.withValues(alpha: 0.65)),
);

class TheoryNote extends StatelessWidget {
  const TheoryNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Text(text, style: TextStyle(fontSize: 11.5, height: 1.4, color: AppColors.textSoft)),
    );
  }
}

class TheoryEmpty extends StatelessWidget {
  const TheoryEmpty(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppColors.textMuted)),
      ),
    );
  }
}

/// Asset'dagi JSON yuklangach [builder] ni chizadi.
class TheoryLoader extends StatelessWidget {
  const TheoryLoader({super.key, required this.name, required this.builder});

  final String name;
  final Widget Function(BuildContext context, Map<String, dynamic> data) builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: TheoryData.load(name),
      builder: (context, snapshot) {
        if (snapshot.hasError) return TheoryEmpty(tr('roadSigns.noData'));
        final data = snapshot.data;
        if (data == null) return const Center(child: CircularProgressIndicator());
        return builder(context, data);
      },
    );
  }
}
