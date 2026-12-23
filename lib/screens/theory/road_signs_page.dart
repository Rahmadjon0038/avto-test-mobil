import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/auth_session.dart';
import '../../services/api_client.dart';
import '../../utils/friendly_error_message.dart';
import '../../widgets/question_network_image.dart';
import '../../widgets/option_key_label.dart';
import 'theory_common.dart';

class RoadSign {
  RoadSign(Map<String, dynamic> json)
    : id = '${json['id']}',
      code = '${json['code'] ?? ''}',
      group = '${json['group'] ?? ''}',
      name = '${json['name'] ?? ''}',
      description = '${json['description'] ?? ''}',
      image = '${json['image'] ?? ''}';

  final String id;
  final String code;
  final String group;
  final String name;
  final String description;
  final String image;
}

/// Belgi rasmi: ilova ichidagi kichik nusxa bo'lsa — undan (internetsiz), aks holda tarmoqdan.
class SignPicture extends StatelessWidget {
  const SignPicture({super.key, required this.sign, this.large = false});

  final RoadSign sign;
  final bool large;

  @override
  Widget build(BuildContext context) {
    if (sign.image.isEmpty) return Center(child: Text(tr('roadSigns.noImage'), style: const TextStyle(fontSize: 10)));
    final network = QuestionNetworkImage(rawImage: sign.image, fit: BoxFit.contain, errorChild: const SizedBox.shrink());
    final file = sign.image.split('?').first.split('/').last;
    final name = file.contains('.') ? file.substring(0, file.lastIndexOf('.')) : file;
    // Kattalashtirilgan ko'rinishda sifatli variant yuklanadi, internet bo'lmasa kichik nusxa qoladi.
    final local = Image.asset(
      signAsset(name),
      fit: BoxFit.contain,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stack) => network,
    );
    if (!large) return local;
    return QuestionNetworkImage(
      rawImage: sign.image,
      fit: BoxFit.contain,
      height: double.infinity,
      placeholderBuilder: (context) => local,
      errorChild: local,
    );
  }
}

enum _Mode { browse, memorize, quiz }

class RoadSignsPage extends StatefulWidget {
  const RoadSignsPage({super.key, required this.session, this.onSessionUpdated});

  final AuthSession session;
  final ValueChanged<AuthSession>? onSessionUpdated;

  @override
  State<RoadSignsPage> createState() => _RoadSignsPageState();
}

class _RoadSignsPageState extends State<RoadSignsPage> {
  late String _accessToken = widget.session.accessToken;
  Future<({List<({String key, String title})> groups, List<RoadSign> signs})>? _future;
  _Mode _mode = _Mode.browse;
  String _query = '';
  String _group = '';
  int _columns = 3;
  final Set<String> _revealed = <String>{};

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<({List<({String key, String title})> groups, List<RoadSign> signs})> _load() async {
    Map<String, List<Map<String, dynamic>>> data;
    try {
      data = await ApiClient.roadSigns(_accessToken);
    } on ApiException catch (error) {
      final refreshToken = widget.session.refreshToken;
      if (error.statusCode != 401 || refreshToken == null || refreshToken.isEmpty) rethrow;
      final active = (await ApiClient.refresh(refreshToken)).copyWith(user: widget.session.user);
      _accessToken = active.accessToken;
      widget.onSessionUpdated?.call(active);
      data = await ApiClient.roadSigns(_accessToken);
    }
    return (
      groups: [for (final g in data['groups']!) (key: '${g['key']}', title: '${g['title']}')],
      signs: data['signs']!.map(RoadSign.new).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TheoryScaffold(
      title: tr('roadSigns.title'),
      actions: [
        if (_mode != _Mode.quiz)
          RoundIconButton(
            icon: _columns == 2 ? Icons.grid_view_rounded : _columns == 3 ? Icons.grid_on_rounded : Icons.apps_rounded,
            tooltip: '${tr('roadSigns.gridLabel')}: $_columns',
            onTap: () => setState(() => _columns = _columns == 4 ? 2 : _columns + 1),
          ),
      ],
      body: FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TheoryEmpty(friendlyErrorMessage(context, snapshot.error)),
                  FilledButton(onPressed: () => setState(() => _future = _load()), child: const Icon(Icons.refresh_rounded)),
                ],
              ),
            );
          }
          final data = snapshot.data!;
          if (data.signs.isEmpty) return TheoryEmpty(tr('roadSigns.noData'));
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_Mode>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(visualDensity: VisualDensity.compact),
                    segments: [
                      for (final (mode, key) in const [
                        (_Mode.browse, 'roadSigns.modeBrowse'),
                        (_Mode.memorize, 'roadSigns.modeMemorize'),
                        (_Mode.quiz, 'roadSigns.modeQuiz'),
                      ])
                        ButtonSegment<_Mode>(value: mode, label: Text(tr(key), style: const TextStyle(fontSize: 12.5))),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (value) => setState(() => _mode = value.first),
                  ),
                ),
              ),
              Expanded(
                child: _mode == _Mode.quiz
                    ? _SignQuiz(signs: data.signs, groups: data.groups)
                    : _buildGrid(data.groups, data.signs),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGrid(List<({String key, String title})> groups, List<RoadSign> signs) {
    // Qidiruv: raqam boshidan (1.1 -> 1.1, 1.10...) yoki nom ichidan.
    final query = normalizeSearch(_query);
    final filtered = signs.where((s) {
      if (_group.isNotEmpty && s.group != _group) return false;
      return query.isEmpty || s.code.startsWith(query) || normalizeSearch(s.name).contains(query);
    }).toList();
    final visible = [
      for (final group in groups)
        if (filtered.any((s) => s.group == group.key))
          (title: group.title, signs: filtered.where((s) => s.group == group.key).toList()),
    ];
    final flat = [for (final group in visible) ...group.signs];
    final memorize = _mode == _Mode.memorize;
    final allOpen = flat.isNotEmpty && flat.every((s) => _revealed.contains(s.id));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: TheorySearchField(hint: tr('roadSigns.search'), onChanged: (value) => setState(() => _query = value)),
        ),
        ChipRow(
          children: [
            TheoryChip(label: tr('roadSigns.all'), selected: _group.isEmpty, onTap: () => setState(() => _group = '')),
            for (final group in groups)
              TheoryChip(label: group.title, selected: _group == group.key, onTap: () => setState(() => _group = group.key)),
          ],
        ),
        if (memorize)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr('roadSigns.revealed', {'n': flat.where((s) => _revealed.contains(s.id)).length, 'total': flat.length}),
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => setState(() {
                    if (allOpen) {
                      _revealed.clear();
                    } else {
                      _revealed.addAll(flat.map((s) => s.id));
                    }
                  }),
                  icon: Icon(allOpen ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 16),
                  label: Text(tr(allOpen ? 'roadSigns.hideNames' : 'roadSigns.showNames')),
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        Expanded(
          child: flat.isEmpty
              ? TheoryEmpty(tr('roadSigns.empty'))
              : CustomScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    for (final group in visible) ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
                        sliver: SliverToBoxAdapter(
                          child: Text(group.title, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.text)),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        sliver: SliverGrid.builder(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: _columns,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: _columns == 2 ? 0.8 : _columns == 3 ? 0.6 : 0.68,
                          ),
                          itemCount: group.signs.length,
                          itemBuilder: (context, i) => _buildCard(group.signs[i], flat, memorize),
                        ),
                      ),
                    ],
                    SliverToBoxAdapter(child: SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom)),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildCard(RoadSign sign, List<RoadSign> flat, bool memorize) {
    final hidden = memorize && !_revealed.contains(sign.id);
    return GestureDetector(
      onTap: () {
        if (!memorize) {
          FocusManager.instance.primaryFocus?.unfocus();
          _openSign(flat, flat.indexOf(sign));
          return;
        }
        setState(() {
          if (!_revealed.remove(sign.id)) _revealed.add(sign.id);
        });
      },
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: theoryCard(),
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                child: SignPicture(sign: sign),
              ),
            ),
            const SizedBox(height: 4),
            Text(sign.code, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: AppColors.primary)),
            // Eng zich ko'rinishda (4 ustun) nom sig'maydi: faqat rasm va raqam.
            if (_columns < 4 || memorize) SizedBox(
              height: 38,
              child: Text(
                hidden ? '?' : sign.name,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: hidden ? 18 : 10,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: hidden ? AppColors.textSoft : AppColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSign(List<RoadSign> signs, int start) {
    final controller = PageController(initialPage: start);
    var index = start;
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          void step(int delta) => controller.animateToPage(
            (index + delta + signs.length) % signs.length,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
          return Dialog(
            backgroundColor: AppColors.surface,
            insetPadding: const EdgeInsets.all(16),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.72,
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
                      onPageChanged: (value) => setDialogState(() => index = value),
                      itemBuilder: (context, i) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            Container(
                              height: 230,
                              width: double.infinity,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                              child: SignPicture(sign: signs[i], large: true),
                            ),
                            const SizedBox(height: 12),
                            Text(signs[i].code, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.primary)),
                            const SizedBox(height: 4),
                            Text(
                              signs[i].name,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text),
                            ),
                            if (signs[i].description.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(signs[i].description, style: TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.text)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(tooltip: tr('roadSigns.prev'), onPressed: () => step(-1), icon: const Icon(Icons.chevron_left_rounded)),
                      Text('${index + 1} / ${signs.length}', style: TextStyle(fontSize: 12, color: AppColors.textSoft)),
                      IconButton(tooltip: tr('roadSigns.next'), onPressed: () => step(1), icon: const Icon(Icons.chevron_right_rounded)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() => WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose()));
  }
}

class _Question {
  _Question(this.sign, this.options, {required this.findImage});

  final RoadSign sign;
  final List<RoadSign> options;
  final bool findImage;
}

/// Har uchinchi savol "rasmini toping", qolganlari "bu qaysi belgi". Chalg'ituvchilar avval shu guruhdan.
List<_Question> _buildQuestions(List<RoadSign> pool, List<RoadSign> all, int count) {
  final random = math.Random();
  final withImages = all.where((s) => s.image.isNotEmpty).toList();
  final picked = pool.where((s) => s.image.isNotEmpty).toList()..shuffle(random);
  String key(RoadSign sign) => sign.name.trim().toLowerCase();

  return [
    for (final (index, sign) in picked.take(count).indexed)
      () {
        final others = withImages.where((o) => o.id != sign.id && key(o) != key(sign)).toList()..shuffle(random);
        final ordered = [...others.where((o) => o.group == sign.group), ...others.where((o) => o.group != sign.group)];
        final names = <String>{};
        final options = <RoadSign>[sign, ...ordered.where((o) => names.add(key(o))).take(3)]..shuffle(random);
        return _Question(sign, options, findImage: index % 3 == 2);
      }(),
  ];
}

class _SignQuiz extends StatefulWidget {
  const _SignQuiz({required this.signs, required this.groups});

  final List<RoadSign> signs;
  final List<({String key, String title})> groups;

  @override
  State<_SignQuiz> createState() => _SignQuizState();
}

class _SignQuizState extends State<_SignQuiz> {
  String _group = '';
  int _count = 10; // 0 = hammasi
  List<_Question>? _questions;
  int _index = 0;
  final Map<int, String> _answers = <int, String>{};

  List<RoadSign> get _pool =>
      widget.signs.where((s) => s.image.isNotEmpty && (_group.isEmpty || s.group == _group)).toList();

  void _start([List<RoadSign>? source]) {
    final base = source ?? _pool;
    final size = source != null || _count == 0 ? base.length : _count;
    setState(() {
      _questions = _buildQuestions(base, widget.signs, size);
      _index = 0;
      _answers.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final questions = _questions;
    final padding = EdgeInsets.fromLTRB(12, 0, 12, 16 + MediaQuery.paddingOf(context).bottom);
    if (questions == null) return ListView(padding: padding, children: [_setup()]);
    if (_index >= questions.length) return ListView(padding: padding, children: _result(questions));
    return ListView(key: ValueKey<int>(_index), padding: padding, children: _question(questions));
  }

  Widget _setup() {
    final pool = _pool;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 8),
      child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.text)),
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: theoryCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr('roadSigns.quizIntro'), style: TextStyle(fontSize: 13.5, height: 1.4, color: AppColors.text)),
          label(tr('roadSigns.quizGroup')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              TheoryChip(label: tr('roadSigns.quizAllGroups'), selected: _group.isEmpty, onTap: () => setState(() => _group = '')),
              for (final group in widget.groups)
                if (widget.signs.any((s) => s.group == group.key))
                  TheoryChip(label: group.title, selected: _group == group.key, onTap: () => setState(() => _group = group.key)),
            ],
          ),
          label(tr('roadSigns.quizCount')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final value in const [10, 20, 30])
                if (value < pool.length)
                  TheoryChip(label: '$value', selected: _count == value, onTap: () => setState(() => _count = value)),
              TheoryChip(
                label: '${tr('roadSigns.quizAll')} ${pool.length}',
                selected: _count == 0 || _count >= pool.length,
                onTap: () => setState(() => _count = 0),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(onPressed: pool.length < 2 ? null : _start, child: Text(tr('roadSigns.quizStart'))),
          ),
        ],
      ),
    );
  }

  List<Widget> _result(List<_Question> questions) {
    final mistakes = [
      for (final (i, q) in questions.indexed)
        if (_answers[i] != q.sign.id) q.sign,
    ];
    final ok = questions.length - mistakes.length;
    final ratio = questions.isEmpty ? 0.0 : ok / questions.length;
    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: theoryCard(),
        child: Column(
          children: [
            Text('${(ratio * 100).round()}%', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.primary)),
            Text(
              tr('roadSigns.quizScore', {'ok': ok, 'total': questions.length}),
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            Text(
              tr(ratio == 1 ? 'roadSigns.quizPerfect' : ratio >= 0.7 ? 'roadSigns.quizGood' : 'roadSigns.quizBad'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (mistakes.isNotEmpty)
                  FilledButton(onPressed: () => _start(mistakes), child: Text(tr('roadSigns.quizRetryMistakes'))),
                OutlinedButton(onPressed: _start, child: Text(tr('roadSigns.quizRetry'))),
                TextButton(onPressed: () => setState(() => _questions = null), child: Text(tr('roadSigns.quizExit'))),
              ],
            ),
          ],
        ),
      ),
      if (mistakes.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
          child: Text(tr('roadSigns.quizMistakes'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text)),
        ),
        for (final sign in mistakes)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(8),
            decoration: theoryCard(),
            child: Row(
              children: [
                Container(width: 52, height: 52, color: Colors.white, padding: const EdgeInsets.all(3), child: SignPicture(sign: sign)),
                const SizedBox(width: 10),
                Expanded(child: Text('${sign.code}  ${sign.name}', style: TextStyle(fontSize: 12.5, color: AppColors.text))),
              ],
            ),
          ),
      ],
    ];
  }

  List<Widget> _question(List<_Question> questions) {
    final question = questions[_index];
    final chosen = _answers[_index];
    final answered = chosen != null;
    final correctSoFar = _answers.entries.where((e) => questions[e.key].sign.id == e.value).length;

    Color border(RoadSign option) {
      if (!answered) return AppColors.border.withValues(alpha: 0.65);
      if (option.id == question.sign.id) return AppColors.success;
      if (option.id == chosen) return AppColors.danger;
      return AppColors.border.withValues(alpha: 0.4);
    }

    Color fill(RoadSign option) {
      if (answered && option.id == question.sign.id) return AppColors.success;
      if (answered && option.id == chosen) return AppColors.danger;
      return AppColors.surface;
    }

    void choose(RoadSign option) {
      if (answered) return;
      setState(() => _answers[_index] = option.id);
    }

    return [
      Row(
        children: [
          Text('${_index + 1} / ${questions.length}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.text)),
          const SizedBox(width: 10),
          Expanded(child: LinearProgressIndicator(minHeight: 5, value: _index / questions.length, backgroundColor: AppColors.surfaceTint)),
          const SizedBox(width: 10),
          Text('✓ $correctSoFar', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF16A34A))),
          IconButton(
            tooltip: tr('roadSigns.quizExit'),
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() => _questions = null),
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
      Text(
        tr(question.findImage ? 'roadSigns.quizFindSign' : 'roadSigns.quizWhatSign'),
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text),
      ),
      const SizedBox(height: 8),
      if (!question.findImage) ...[
        Container(
          height: 150,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: SignPicture(sign: question.sign),
        ),
        const SizedBox(height: 8),
        for (final (position, option) in question.options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: GestureDetector(
              onTap: () => choose(option),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: theoryCard(color: fill(option), border: border(option)),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(color: AppColors.surfaceSoft, shape: BoxShape.circle),
                      child: OptionKeyLabel(position),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(option.name, style: TextStyle(fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w600, color: answered && (option.id == question.sign.id || option.id == chosen) ? Colors.white : AppColors.text))),
                  ],
                ),
              ),
            ),
          ),
      ] else ...[
        Text('«${question.sign.name}»', style: TextStyle(fontSize: 14, height: 1.3, color: AppColors.text)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.15,
          children: [
            for (final (position, option) in question.options.indexed)
              GestureDetector(
                onTap: () => choose(option),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border(option), width: answered ? 3 : 1),
                  ),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text('F${position + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.black54)),
                      ),
                      Expanded(child: SignPicture(sign: option)),
                      if (answered) Text(option.code, style: const TextStyle(fontSize: 11, color: Colors.black87)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
      if (answered) ...[
        const SizedBox(height: 8),
        Text(
          chosen == question.sign.id
              ? tr('roadSigns.quizCorrect')
              : '${tr('roadSigns.quizWrong')} — ${question.sign.code} ${question.sign.name}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: chosen == question.sign.id ? AppColors.success : AppColors.danger,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton(
            onPressed: () => setState(() => _index += 1),
            child: Text(tr(_index + 1 >= questions.length ? 'roadSigns.quizFinish' : 'roadSigns.quizNext')),
          ),
        ),
      ],
    ];
  }
}
