import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_colors.dart';
import 'theory_common.dart';

const String _readKey = 'rules_read_v1';
const String _lastKey = 'rules_last_v1';
const String _fontKey = 'rules_font_v1';
const List<String> _groupOrder = <String>['decree', 'rules', 'signs', 'markings', 'annex'];

typedef _Json = Map<String, dynamic>;

String get _dataName => 'rules_${TheoryData.lang}';

String _anchorOf(_Json block, int index) => block['id']?.toString() ?? 'b$index';

String _partsText(dynamic parts) =>
    ((parts as List?) ?? const []).map((p) => p is String ? p : (p as Map)['t']?.toString() ?? '').join();

String _blockText(_Json block) {
  final rows = block['rows'] as List?;
  final body = rows != null
      ? rows.map((row) => (row as List).map(_partsText).join(' ')).join(' ')
      : _partsText(block['p']);
  return '${block['l'] ?? ''} $body'.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _numbered(_Json section) {
  final num = section['num']?.toString() ?? '';
  return num.isEmpty ? '${section['title']}' : '$num. ${section['title']}';
}

/// Matn bo'yicha qidiruv (kamida 2 belgi, ko'pi bilan 60 natija).
List<({String slug, String anchor, String section, String snippet})> _search(List<_Json> sections, String query) {
  final q = normalizeSearch(query);
  final found = <({String slug, String anchor, String section, String snippet})>[];
  if (q.length < 2) return found;
  for (final section in sections) {
    final blocks = maps(section['blocks']);
    for (var i = 0; i < blocks.length && found.length < 60; i++) {
      if (blocks[i]['k'] == 'amend') continue;
      final text = _blockText(blocks[i]);
      final at = normalizeSearch(text).indexOf(q);
      if (at < 0) continue;
      final start = (at - 50).clamp(0, text.length);
      final end = (at + q.length + 100).clamp(start, text.length);
      found.add((
        slug: section['slug'].toString(),
        anchor: _anchorOf(blocks[i], i),
        section: _numbered(section),
        snippet: '${start > 0 ? '…' : ''}${text.substring(start, end)}…',
      ));
    }
  }
  return found;
}

Widget _resultTile(({String slug, String anchor, String section, String snippet}) item, VoidCallback onTap) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: theoryCard(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.section, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary)),
            const SizedBox(height: 3),
            Text(item.snippet, style: TextStyle(fontSize: 12.5, height: 1.35, color: AppColors.text)),
          ],
        ),
      ),
    ),
  );
}

class RulesPage extends StatefulWidget {
  const RulesPage({super.key});

  @override
  State<RulesPage> createState() => _RulesPageState();
}

class _RulesPageState extends State<RulesPage> {
  String _query = '';
  Set<String> _read = <String>{};
  String _last = '';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _read = (prefs.getStringList(_readKey) ?? const <String>[]).toSet();
      _last = prefs.getString(_lastKey) ?? '';
    });
  }

  Future<void> _open(_Json data, String slug, {String? anchor}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _RuleReaderPage(data: data, slug: slug, anchor: anchor)),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return TheoryScaffold(
      title: tr('rules.title'),
      body: TheoryLoader(
        key: ValueKey<String>(_dataName),
        name: _dataName,
        builder: (context, data) {
          final sections = maps(data['sections']);
          final searching = _query.trim().length >= 2;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: TheorySearchField(hint: tr('rules.search'), onChanged: (value) => setState(() => _query = value)),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(12, 0, 12, 16 + MediaQuery.paddingOf(context).bottom),
                  children: searching ? _results(data, sections) : _contents(data, sections),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _results(_Json data, List<_Json> sections) {
    final results = _search(sections, _query);
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(tr('rules.found', {'n': results.length}), style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ),
      for (final item in results) _resultTile(item, () => _open(data, item.slug, anchor: item.anchor)),
    ];
  }

  List<Widget> _contents(_Json data, List<_Json> sections) {
    final last = sections.where((s) => s['slug'] == _last).firstOrNull;
    final done = sections.where((s) => _read.contains(s['slug'])).length;
    return [
      if (last != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => _open(data, _last),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: theoryCard(color: AppColors.surfaceTint),
              child: Row(
                children: [
                  Icon(Icons.auto_stories_rounded, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('rules.continue'), style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        Text(_numbered(last), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.text)),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_rounded, color: AppColors.primary, size: 18),
                ],
              ),
            ),
          ),
        ),
      ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          minHeight: 5,
          value: sections.isEmpty ? 0 : done / sections.length,
          backgroundColor: AppColors.surface,
          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF059669)),
        ),
      ),
      const SizedBox(height: 4),
      Text(tr('rules.readCount', {'done': done, 'total': sections.length}), style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
      for (final key in _groupOrder)
        if (sections.any((s) => s['group'] == key)) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
            child: Text(
              sections.firstWhere((s) => s['group'] == key)['groupTitle'].toString(),
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.text),
            ),
          ),
          for (final section in sections.where((s) => s['group'] == key))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: GestureDetector(
                onTap: () => _open(data, section['slug'].toString()),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: theoryCard(),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 30,
                        child: Text(
                          (section['num']?.toString() ?? '').isEmpty ? '§' : section['num'].toString(),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.primary),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          section['title'].toString(),
                          style: TextStyle(fontSize: 13, height: 1.3, fontWeight: FontWeight.w600, color: AppColors.text),
                        ),
                      ),
                      if (_read.contains(section['slug']))
                        const Icon(Icons.check_rounded, size: 18, color: Color(0xFF16A34A)),
                    ],
                  ),
                ),
              ),
            ),
        ],
    ];
  }
}

class _RuleReaderPage extends StatefulWidget {
  const _RuleReaderPage({required this.data, required this.slug, this.anchor});

  final _Json data;
  final String slug;
  final String? anchor;

  @override
  State<_RuleReaderPage> createState() => _RuleReaderPageState();
}

class _RuleReaderPageState extends State<_RuleReaderPage> {
  late final List<_Json> _sections = maps(widget.data['sections']);
  late final String _imgBase = widget.data['imgBase']?.toString() ?? '';
  late final Map<String, String> _anchors = <String, String>{
    for (final section in _sections)
      for (final block in maps(section['blocks']))
        if (block['id'] != null) block['id'].toString(): section['slug'].toString(),
  };
  late int _index = _sections.indexWhere((s) => s['slug'] == widget.slug).clamp(0, _sections.length - 1);
  final Map<String, GlobalKey> _keys = <String, GlobalKey>{};
  final ScrollController _scroll = ScrollController();
  Set<String> _read = <String>{};
  double _font = 15;
  String? _flash;
  Timer? _flashTimer;

  final Map<String, TapGestureRecognizer> _tappers = <String, TapGestureRecognizer>{};

  TapGestureRecognizer _tapper(String anchor) =>
      _tappers.putIfAbsent(anchor, () => TapGestureRecognizer()..onTap = () => _openRef(anchor));

  _Json get _section => _sections[_index];
  String get _slug => _section['slug'].toString();

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    if (widget.anchor != null) _jumpTo(widget.anchor!);
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastKey, _slug);
    if (!mounted) return;
    setState(() {
      _read = (prefs.getStringList(_readKey) ?? const <String>[]).toSet();
      _font = prefs.getDouble(_fontKey) ?? 15;
    });
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    for (final tapper in _tappers.values) {
      tapper.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _jumpTo(String anchor) {
    setState(() => _flash = anchor);
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _flash = null);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[anchor]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(target, alignment: 0.3, duration: const Duration(milliseconds: 250));
      }
    });
  }

  void _setFont(double delta) {
    setState(() => _font = (_font + delta).clamp(13, 22));
    SharedPreferences.getInstance().then((prefs) => prefs.setDouble(_fontKey, _font));
  }

  void _markRead(bool value) {
    setState(() {
      if (value) {
        _read.add(_slug);
      } else {
        _read.remove(_slug);
      }
    });
    SharedPreferences.getInstance().then((prefs) => prefs.setStringList(_readKey, _read.toList()));
  }

  void _go(int index) {
    setState(() {
      _index = index;
      _flash = null;
      _keys.clear();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    SharedPreferences.getInstance().then((prefs) => prefs.setString(_lastKey, _slug));
  }

  /// "89-band", belgi yoki chiziqqa havola.
  void _openRef(String anchor) {
    final target = _anchors[anchor];
    if (target == null) return;
    if (target == _slug) {
      _jumpTo(anchor);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _RuleReaderPage(data: widget.data, slug: target, anchor: anchor)),
    );
  }

  Future<void> _openContents() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.8,
        child: ListView(
          padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + MediaQuery.paddingOf(sheetContext).bottom),
          children: [
            for (var i = 0; i < _sections.length; i++)
              ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                selected: i == _index,
                title: Text(_numbered(_sections[i]), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                trailing: _read.contains(_sections[i]['slug']) ? const Icon(Icons.check_rounded, size: 16) : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _go(i);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSearch() {
    var query = '';
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.85,
        child: StatefulBuilder(
          builder: (context, setSheetState) {
            // Avval shu bo'limdagi natijalar.
            final results = _search(_sections, query);
            final ordered = [...results.where((r) => r.slug == _slug), ...results.where((r) => r.slug != _slug)];
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TheorySearchField(
                    hint: tr('rules.search'),
                    autofocus: true,
                    onChanged: (value) => setSheetState(() => query = value),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom),
                    children: [
                      for (final item in ordered)
                        _resultTile(item, () {
                          Navigator.of(sheetContext).pop();
                          final index = _sections.indexWhere((s) => s['slug'] == item.slug);
                          if (index != _index) _go(index);
                          _jumpTo(item.anchor);
                        }),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _thumb(String name, double size) => Image.asset(
    signAsset(name),
    width: size,
    height: size,
    fit: BoxFit.contain,
    errorBuilder: (context, error, stack) => CachedNetworkImage(
      imageUrl: '$_imgBase/images/l/$name.webp',
      width: size,
      height: size,
      fit: BoxFit.contain,
    ),
  );

  List<InlineSpan> _spans(dynamic parts) {
    final spans = <InlineSpan>[];
    for (final part in (parts as List?) ?? const []) {
      if (part is String) {
        spans.add(TextSpan(text: part));
        continue;
      }
      final map = part as Map;
      final text = map['t']?.toString() ?? '';
      final image = map['img']?.toString();
      final to = map['to']?.toString();
      switch (map['k']) {
        case 'strong' || 'b':
          spans.add(TextSpan(text: text, style: const TextStyle(fontWeight: FontWeight.w800)));
        case 'i' || 'em':
          spans.add(TextSpan(text: text, style: const TextStyle(fontStyle: FontStyle.italic)));
        case 'u':
          spans.add(TextSpan(text: text, style: const TextStyle(decoration: TextDecoration.underline)));
        case 'sup' || 'sub':
          spans.add(TextSpan(text: text, style: TextStyle(fontSize: _font * 0.7)));
        case 'img':
          if (image != null) {
            spans.add(WidgetSpan(alignment: PlaceholderAlignment.middle, child: _thumb(image, _font * 1.6)));
          }
        case 'band' || 'sign' || 'line':
          // Matn oddiy TextSpan: "42-bandida" kabi so'zlar ikki qatorga bo'linmaydi.
          if (image != null) {
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: GestureDetector(
                  onTap: to == null ? null : () => _openRef(to),
                  child: Padding(padding: const EdgeInsets.only(right: 2), child: _thumb(image, _font * 1.3)),
                ),
              ),
            );
          }
          spans.add(
            TextSpan(
              text: text,
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
              recognizer: to == null ? null : _tapper(to),
            ),
          );
        default:
          spans.add(TextSpan(text: text));
      }
    }
    return spans;
  }

  Widget _text(_Json block, {TextStyle? style}) {
    final label = block['l']?.toString() ?? '';
    return Text.rich(
      TextSpan(
        children: [
          if (label.isNotEmpty) TextSpan(text: '$label ', style: const TextStyle(fontWeight: FontWeight.w900)),
          ..._spans(block['p']),
        ],
      ),
      style: TextStyle(fontSize: _font, height: 1.45, color: AppColors.text).merge(style),
    );
  }

  void _zoom(_Json block) {
    final signs = maps(_section['blocks']).where((b) => b['k'] == 'sign' && ((b['img'] as List?)?.isNotEmpty ?? false)).toList();
    final start = signs.indexWhere((b) => b['id'] == block['id'] && b['l'] == block['l']);
    final controller = PageController(initialPage: start < 0 ? 0 : start);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        insetPadding: const EdgeInsets.all(16),
        child: SizedBox(
          height: MediaQuery.sizeOf(dialogContext).height * 0.7,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(onPressed: () => Navigator.of(dialogContext).pop(), icon: const Icon(Icons.close_rounded)),
              ),
              Expanded(
                child: PageView.builder(
                  controller: controller,
                  itemCount: signs.length,
                  itemBuilder: (context, i) => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: [
                        for (final name in (signs[i]['img'] as List))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: CachedNetworkImage(
                              imageUrl: '$_imgBase/images/l/$name.webp',
                              height: 200,
                              fit: BoxFit.contain,
                              placeholder: (context, url) => Image.asset(signAsset('$name'), height: 200, fit: BoxFit.contain),
                              errorWidget: (context, url, error) => Image.asset(signAsset('$name'), height: 200, fit: BoxFit.contain),
                            ),
                          ),
                        _text(signs[i]),
                        const SizedBox(height: 10),
                        Text('${i + 1} / ${signs.length}', style: TextStyle(fontSize: 12, color: AppColors.textSoft)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() => WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose()));
  }

  Widget _block(_Json block, int index) {
    final anchor = _anchorOf(block, index);
    final key = _keys.putIfAbsent(anchor, GlobalKey.new);
    final Widget child;
    switch (block['k']) {
      case 'h':
        child = Padding(
          padding: const EdgeInsets.only(top: 6),
          child: _text(block, style: TextStyle(fontSize: _font + 1, fontWeight: FontWeight.w900)),
        );
      case 'amend':
        child = Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            dense: true,
            tilePadding: EdgeInsets.zero,
            title: Text(tr('rules.amendment'), style: TextStyle(fontSize: 11.5, color: AppColors.textSoft)),
            children: [_text(block, style: TextStyle(fontSize: _font - 3, color: AppColors.textMuted))],
          ),
        );
      case 'table':
        child = _table(block);
      case 'sign':
        final images = (block['img'] as List?) ?? const [];
        child = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (images.isNotEmpty) ...[
              GestureDetector(
                onTap: () => _zoom(block),
                child: Column(
                  children: [
                    for (final name in images)
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                        child: _thumb('$name', 56),
                      ),
                    Icon(Icons.zoom_in_rounded, size: 16, color: AppColors.textSoft),
                  ],
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(child: _text(block)),
          ],
        );
      default:
        final images = (block['img'] as List?) ?? const [];
        child = images.isEmpty
            ? _text(block)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(spacing: 8, children: [for (final name in images) _thumb('$name', 72)]),
                  _text(block),
                ],
              );
    }
    return AnimatedContainer(
      key: key,
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _flash == anchor ? const Color(0x55FACC15) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
  }

  Widget _table(_Json block) {
    final rows = ((block['rows'] as List?) ?? const []).cast<List>();
    if (rows.isEmpty) return const SizedBox.shrink();
    final columns = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
    final wide = columns > 3;
    final table = Table(
      border: TableBorder.all(color: AppColors.border),
      defaultColumnWidth: wide ? const FixedColumnWidth(130) : const FlexColumnWidth(),
      children: [
        for (final row in rows)
          TableRow(
            children: [
              for (var i = 0; i < columns; i++)
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: i < row.length
                      ? Text.rich(
                          TextSpan(children: _spans(row[i])),
                          style: TextStyle(fontSize: _font - 2, height: 1.3, color: AppColors.text),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
    return wide ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: table) : table;
  }

  @override
  Widget build(BuildContext context) {
    final section = _section;
    final blocks = maps(section['blocks']);
    final isRead = _read.contains(_slug);
    return TheoryScaffold(
      title: '${_index + 1} / ${_sections.length}',
      subtitle: section['groupTitle'].toString(),
      actions: [
        RoundIconButton(icon: Icons.search_rounded, tooltip: tr('rules.search'), onTap: _openSearch),
        const SizedBox(width: 6),
        RoundIconButton(icon: Icons.list_rounded, tooltip: tr('rules.contents'), onTap: _openContents),
        const SizedBox(width: 6),
        RoundIconButton(icon: Icons.text_decrease_rounded, tooltip: tr('rules.smaller'), onTap: () => _setFont(-1)),
        const SizedBox(width: 6),
        RoundIconButton(icon: Icons.text_increase_rounded, tooltip: tr('rules.bigger'), onTap: () => _setFont(1)),
      ],
      body: SingleChildScrollView(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(12, 4, 12, 16 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                _numbered(section),
                style: TextStyle(fontSize: _font + 4, height: 1.25, fontWeight: FontWeight.w900, color: AppColors.text),
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < blocks.length; i++) _block(blocks[i], i),
            const SizedBox(height: 8),
            Center(
              child: TheoryChip(
                label: tr(isRead ? 'rules.read' : 'rules.markRead'),
                icon: Icons.check_rounded,
                selected: isRead,
                onTap: () => _markRead(!isRead),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (_index > 0)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _go(_index - 1),
                      icon: const Icon(Icons.chevron_left_rounded, size: 18),
                      label: Text(_sections[_index - 1]['title'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                if (_index > 0 && _index < _sections.length - 1) const SizedBox(width: 8),
                if (_index < _sections.length - 1)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _markRead(true);
                        _go(_index + 1);
                      },
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.chevron_right_rounded, size: 18),
                      label: Text(_sections[_index + 1]['title'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ),
                  ),
              ],
            ),
            TheoryNote(tr('rules.source')),
          ],
        ),
      ),
    );
  }
}
