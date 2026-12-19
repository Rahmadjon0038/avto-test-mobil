import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_colors.dart';
import 'theory_common.dart';

const String _learnedKey = 'cheats_learned_v1';

const Map<String, IconData> _sheetIcons = <String, IconData>{
  'speed-limits': Icons.speed_rounded,
  'no-stopping': Icons.do_not_disturb_on_rounded,
  'cargo-placement': Icons.inventory_2_rounded,
  'towing': Icons.link_rounded,
  'people-transport': Icons.groups_rounded,
  'ages-licenses': Icons.badge_rounded,
  'vehicle-types': Icons.two_wheeler_rounded,
  'railway': Icons.train_rounded,
  'maneuvers': Icons.swap_horiz_rounded,
  'lights-signals': Icons.lightbulb_rounded,
  'tech-condition': Icons.build_rounded,
  'id-signs': Icons.sell_rounded,
};

const Map<String, Color> _toneColors = <String, Color>{
  'red': Color(0xFFF43F5E),
  'blue': Color(0xFF3B82F6),
  'orange': Color(0xFFF97316),
  'purple': Color(0xFF8B5CF6),
  'green': Color(0xFF10B981),
  'yellow': Color(0xFFCA8A04),
};

Color _tone(Map<String, dynamic> sheet) => _toneColors[sheet['tone']] ?? const Color(0xFF3B82F6);

List<Map<String, dynamic>> _rowsOf(Map<String, dynamic> sheet) =>
    [for (final group in maps(sheet['groups'])) ...maps(group['rows'])];

Future<Set<String>> _loadLearned() async {
  final prefs = await SharedPreferences.getInstance();
  return (prefs.getStringList(_learnedKey) ?? const <String>[]).toSet();
}

Future<void> _saveLearned(Set<String> learned) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(_learnedKey, learned.toList());
}

/// Qiymat katagi: savol + katta raqam. [hidden] bo'lsa "?" ko'rsatadi.
class _Value extends StatelessWidget {
  const _Value({required this.row, required this.color, this.hidden = false, this.onReveal});

  final Map<String, dynamic> row;
  final Color color;
  final bool hidden;
  final VoidCallback? onReveal;

  @override
  Widget build(BuildContext context) {
    final pre = pick(row['qPre']);
    final post = pick(row['qPost']);
    final unit = pick(row['unit']);
    final small = TextStyle(fontSize: 10, height: 1.2, color: AppColors.textMuted);
    return GestureDetector(
      onTap: hidden ? onReveal : null,
      child: Container(
        width: 76,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: hidden
            ? Text('?', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color))
            : Column(
                children: [
                  if (pre.isNotEmpty) Text(pre, textAlign: TextAlign.center, style: small),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${row['num']}',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
                    ),
                  ),
                  if (unit.isNotEmpty) Text(unit, textAlign: TextAlign.center, style: small),
                  if (post.isNotEmpty) Text(post, textAlign: TextAlign.center, style: small),
                ],
              ),
      ),
    );
  }
}

Widget _rowText(Map<String, dynamic> row, {String? from}) {
  final note = pick(row['note']);
  final refs = (row['refs'] as List?) ?? const [];
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(pick(row['label']), style: TextStyle(fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w600, color: AppColors.text)),
      if (note.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(note, style: TextStyle(fontSize: 12, height: 1.3, color: AppColors.textMuted)),
        ),
      if (refs.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(refs.map(pick).join(' · '), style: TextStyle(fontSize: 11, color: AppColors.textSoft)),
        ),
      if (from != null)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(from, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ),
    ],
  );
}

class _Bar extends StatelessWidget {
  const _Bar({required this.done, required this.total, required this.color});

  final int done;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        minHeight: 5,
        value: total == 0 ? 0 : done / total,
        backgroundColor: AppColors.surfaceSoft,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

class CheatsheetsPage extends StatefulWidget {
  const CheatsheetsPage({super.key});

  @override
  State<CheatsheetsPage> createState() => _CheatsheetsPageState();
}

class _CheatsheetsPageState extends State<CheatsheetsPage> {
  String _query = '';
  Set<String> _learned = <String>{};

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final learned = await _loadLearned();
    if (mounted) setState(() => _learned = learned);
  }

  Future<void> _openSheet(List<Map<String, dynamic>> sheets, int index, {String? rowId}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _CheatSheetPage(sheets: sheets, index: index, rowId: rowId)),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return TheoryScaffold(
      title: tr('cheats.title'),
      subtitle: tr('cheats.subtitle'),
      body: TheoryLoader(
        name: 'cheatsheets',
        builder: (context, data) {
          final sheets = maps(data['sheets']);
          final query = normalizeSearch(_query);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: TheorySearchField(hint: tr('cheats.search'), onChanged: (value) => setState(() => _query = value)),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(12, 0, 12, 16 + MediaQuery.paddingOf(context).bottom),
                  children: query.isEmpty ? _sheetCards(sheets) : _results(sheets, query),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _results(List<Map<String, dynamic>> sheets, String query) {
    final found = <Widget>[];
    for (var i = 0; i < sheets.length; i++) {
      for (final row in _rowsOf(sheets[i])) {
        if (found.length >= 40) break;
        final text = [
          row['num'].toString(),
          for (final key in const ['unit', 'qPre', 'qPost', 'label', 'note']) pick(row[key]),
        ].join(' ');
        if (!normalizeSearch(text).contains(query)) continue;
        found.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => _openSheet(sheets, i, rowId: row['id'].toString()),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: theoryCard(),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Value(row: row, color: _tone(sheets[i])),
                    const SizedBox(width: 10),
                    Expanded(child: _rowText(row, from: pick(sheets[i]['title']))),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    }
    return found.isEmpty ? [TheoryEmpty(tr('cheats.empty'))] : found;
  }

  List<Widget> _sheetCards(List<Map<String, dynamic>> sheets) {
    return [
      for (var i = 0; i < sheets.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openSheet(sheets, i),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: theoryCard(),
                child: _sheetCard(sheets[i]),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _sheetCard(Map<String, dynamic> sheet) {
    final color = _tone(sheet);
    final rows = _rowsOf(sheet);
    final done = rows.where((row) => _learned.contains(row['id'])).length;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(12)),
          child: Icon(_sheetIcons[sheet['slug']] ?? Icons.note_rounded, color: color, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(pick(sheet['title']), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.text)),
              Text(pick(sheet['desc']), style: TextStyle(fontSize: 12, height: 1.3, color: AppColors.textMuted)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: _Bar(done: done, total: rows.length, color: color)),
                  const SizedBox(width: 8),
                  Text(
                    tr('cheats.learnedShort', {'done': done, 'total': rows.length}),
                    style: TextStyle(fontSize: 11, color: AppColors.textSoft),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CheatSheetPage extends StatefulWidget {
  const _CheatSheetPage({required this.sheets, required this.index, this.rowId});

  final List<Map<String, dynamic>> sheets;
  final int index;
  final String? rowId;

  @override
  State<_CheatSheetPage> createState() => _CheatSheetPageState();
}

class _CheatSheetPageState extends State<_CheatSheetPage> {
  late int _index = widget.index;
  Set<String> _learned = <String>{};
  bool _hideValues = false;
  final Set<String> _revealed = <String>{};
  final GlobalKey _targetKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadLearned().then((learned) {
      if (mounted) setState(() => _learned = learned);
    });
    if (widget.rowId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _targetKey.currentContext;
        if (target != null) Scrollable.ensureVisible(target, alignment: 0.3);
      });
    }
  }

  void _toggle(String id) {
    setState(() {
      if (!_learned.remove(id)) _learned.add(id);
    });
    _saveLearned(_learned);
  }

  void _go(int index) {
    setState(() {
      _index = index;
      _revealed.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final sheet = widget.sheets[_index];
    final color = _tone(sheet);
    final rows = _rowsOf(sheet);
    final done = rows.where((row) => _learned.contains(row['id'])).length;
    final tip = Map<String, dynamic>.from((sheet['tip'] as Map?) ?? const {});
    final source = pick(sheet['source']);

    return TheoryScaffold(
      title: pick(sheet['title']),
      body: SingleChildScrollView(
        key: ValueKey<int>(_index),
        padding: EdgeInsets.fromLTRB(12, 0, 12, 16 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(pick(sheet['desc']), style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
            const SizedBox(height: 8),
            _Bar(done: done, total: rows.length, color: color),
            const SizedBox(height: 4),
            Text(
              tr('cheats.learned', {'done': done, 'total': rows.length}),
              style: TextStyle(fontSize: 11.5, color: AppColors.textSoft),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                TheoryChip(
                  label: tr(_hideValues ? 'cheats.showValues' : 'cheats.hideValues'),
                  icon: _hideValues ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                  selected: _hideValues,
                  onTap: () => setState(() {
                    _hideValues = !_hideValues;
                    _revealed.clear();
                  }),
                ),
                if (done > 0)
                  TheoryChip(
                    label: tr('cheats.reset'),
                    icon: Icons.restart_alt_rounded,
                    selected: false,
                    onTap: () {
                      setState(() {
                        _learned.removeAll(rows.map((row) => row['id']));
                        _revealed.clear();
                      });
                      _saveLearned(_learned);
                    },
                  ),
              ],
            ),
            if (_hideValues)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(tr('cheats.hideHint'), style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ),
            for (final group in maps(sheet['groups'])) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                child: Text(pick(group['title']), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.text)),
              ),
              for (final row in maps(group['rows'])) _buildRow(row, color),
            ],
            if (pick(tip['body']).isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: theoryCard(color: color.withValues(alpha: 0.1), border: color.withValues(alpha: 0.35)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pick(tip['title']), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.text)),
                    const SizedBox(height: 4),
                    Text(pick(tip['body']), style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.text)),
                  ],
                ),
              ),
            if (source.isNotEmpty) TheoryNote(source),
            Row(
              children: [
                if (_index > 0)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _go(_index - 1),
                      icon: const Icon(Icons.chevron_left_rounded, size: 18),
                      label: Text(pick(widget.sheets[_index - 1]['title']), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                if (_index > 0 && _index < widget.sheets.length - 1) const SizedBox(width: 8),
                if (_index < widget.sheets.length - 1)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _go(_index + 1),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.chevron_right_rounded, size: 18),
                      label: Text(pick(widget.sheets[_index + 1]['title']), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(Map<String, dynamic> row, Color color) {
    final id = row['id'].toString();
    final learned = _learned.contains(id);
    final target = id == widget.rowId;
    return Container(
      key: target ? _targetKey : null,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: theoryCard(border: target ? color : null),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Value(
            row: row,
            color: color,
            hidden: _hideValues && !_revealed.contains(id),
            onReveal: () => setState(() => _revealed.add(id)),
          ),
          const SizedBox(width: 10),
          Expanded(child: _rowText(row)),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: tr(learned ? 'cheats.unmark' : 'cheats.mark'),
            onPressed: () => _toggle(id),
            icon: Icon(
              learned ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded,
              color: learned ? const Color(0xFF16A34A) : AppColors.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}
