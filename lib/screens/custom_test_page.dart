import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/media_urls.dart';
import '../models/auth_session.dart';
import '../models/ticket_summary.dart';
import '../models/topic_question.dart';
import '../l10n/app_strings.dart';
import '../services/api_client.dart';
import '../services/question_page_settings_store.dart';
import '../utils/friendly_error_message.dart';
import '../widgets/question_explanation_footer.dart';
import '../widgets/question_network_image.dart';
import '../widgets/question_result_modal.dart';
import '../widgets/question_swipe_detector.dart';
import '../widgets/test_metrics.dart';
import '../widgets/two_step_confirm.dart';

class CustomTestPage extends StatefulWidget {
  const CustomTestPage({
    super.key,
    required this.session,
    required this.ticket,
    this.onSessionUpdated,
  });

  final AuthSession session;
  final TicketSummary ticket;
  final ValueChanged<AuthSession>? onSessionUpdated;

  @override
  State<CustomTestPage> createState() => _CustomTestPageState();
}

int _newPoolSeed() => math.Random().nextInt(0x7fffffff) + 1;

class _CustomTestPageState extends State<CustomTestPage> {
  final TwoStepConfirm _twoStep = TwoStepConfirm();
  final QuestionImagePreloader _imagePreloader = QuestionImagePreloader();
  late Future<List<TopicQuestion>> _questionsFuture;
  final List<int?> _answers = <int?>[];
  // Savollar to'plami shu seed bilan biletlar bankidan tasodifiy tanlanadi: har kirishda va har
  // "qayta boshlash"da yangilanadi (server ham progress hisoblashda xuddi shu seedni ishlatadi).
  int _poolSeed = _newPoolSeed();
  int _currentIndex = 0;
  int? _selectedIndex;
  bool _resultShown = false;
  bool _shuffleQuestions = false;
  bool _autoAdvanceEnabled = true;
  List<TopicQuestion>? _loadedQuestions;
  late String _accessToken;
  String? _languageCode;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _questionCardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _accessToken = widget.session.accessToken;
    _languageCode = AppLanguageStore.currentCode;
    _questionsFuture = _loadQuestions();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentLanguage = AppLanguageScope.of(context).languageCode;
    if (_languageCode == currentLanguage) return;
    _languageCode = currentLanguage;
    setState(() {
      _questionsFuture = _loadQuestions();
      _answers.clear();
      _currentIndex = 0;
      _selectedIndex = null;
      _resultShown = false;
      _loadedQuestions = null;
    });
  }

  Future<List<TopicQuestion>> _loadQuestions() async {
    final settings = await QuestionPageSettingsStore.load();
    if (!mounted) return const <TopicQuestion>[];
    _shuffleQuestions = settings.shuffleQuestions;
    _autoAdvanceEnabled = settings.autoAdvance;

    try {
      final questions = await ApiClient.customTestQuestions(
        accessToken: _accessToken,
        testId: widget.ticket.id,
        seed: _poolSeed,
      );
      final result = List<TopicQuestion>.from(questions);
      if (_shuffleQuestions) {
        result.shuffle();
      }
      return result;
    } on ApiException catch (error) {
      final refreshToken = widget.session.refreshToken;
      if (error.statusCode != 401 ||
          refreshToken == null ||
          refreshToken.isEmpty) {
        rethrow;
      }

      final refreshed = await ApiClient.refresh(refreshToken);
      if (!mounted) return const <TopicQuestion>[];
      final active = refreshed.copyWith(user: widget.session.user);

      setState(() {
        _accessToken = active.accessToken;
      });
      widget.onSessionUpdated?.call(active);

      return ApiClient.customTestQuestions(
        accessToken: active.accessToken,
        testId: widget.ticket.id,
        seed: _poolSeed,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: QuestionSwipeDetector(
          onSwipeLeft: _resultShown
              ? () => _showLockedRestartModal()
              : _goToNextQuestion,
          onSwipeRight: _resultShown
              ? () => _showLockedRestartModal()
              : _goToPreviousQuestion,
          child: Padding(
            padding: const EdgeInsets.all(TestMetrics.pagePadding),
            child: FutureBuilder<List<TopicQuestion>>(
              future: _questionsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return _EmptyState(
                    title: strings.t('no_questions_custom'),
                    subtitle: strings.t('no_questions_custom_sub'),
                    buttonText: strings.t('back'),
                    onPressed: () => Navigator.of(context).pop(),
                  );
                }

                final questions = snapshot.data ?? const <TopicQuestion>[];
                if (questions.isEmpty) {
                  return _EmptyState(
                    title: strings.t('no_questions_custom'),
                    subtitle: strings.t('no_questions_custom_sub'),
                    buttonText: strings.t('back'),
                    onPressed: () => Navigator.of(context).pop(),
                  );
                }

                _loadedQuestions = questions;
                final question = questions[_currentIndex];
                _imagePreloader.run(
                  context,
                  questions.map((item) => item.image).toList(),
                  _currentIndex,
                );
                final locked = _resultShown;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Material(
                          color: AppColors.surface,
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: TestMetrics.headerButton,
                              height: TestMetrics.headerButton,
                              child: Icon(Icons.arrow_back_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.ticket.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_currentIndex + 1}/${questions.length} ${strings.t('questions_label')}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        _SettingsButton(
                          onTap: () => showQuestionPageSettingsSheet(
                            context: context,
                            shuffleQuestions: _shuffleQuestions,
                            autoAdvance: _autoAdvanceEnabled,
                            onShuffleChanged: (value) {
                              setState(() {
                                _shuffleQuestions = value;
                                _currentIndex = 0;
                                _selectedIndex = null;
                                _answers.clear();
                                _resultShown = false;
                                _loadedQuestions = null;
                                _questionsFuture = _loadQuestions();
                              });
                            },
                            onAutoAdvanceChanged: (value) {
                              setState(() {
                                _autoAdvanceEnabled = value;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _QuestionNavigator(
                              total: questions.length,
                              currentIndex: _currentIndex,
                              answeredStates: _answers,
                              correctAnswers: questions
                                  .map((question) => question.correctIndex)
                                  .toList(),
                              onTap: (index) {
                                if (locked) {
                                  _showLockedRestartModal();
                                  return;
                                }
                                setState(() {
                                  _currentIndex = index;
                                  _selectedIndex = _answerFor(_currentIndex);
                                });
                                _scrollCurrentQuestionIntoView();
                              },
                            ),
                            const SizedBox(height: 8),
                            Container(
                              key: _questionCardKey,
                              width: double.infinity,
                              padding: const EdgeInsets.all(TestMetrics.cardPadding),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(TestMetrics.cardRadius),
                                border: Border.all(
                                  color: AppColors.border.withValues(
                                    alpha: 0.72,
                                  ),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x08000000),
                                    blurRadius: 14,
                                    offset: Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    question.text,
                                    style: TextStyle(
                                      fontSize: 15,
                                      height: 1.28,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  GestureDetector(
                                    onTap: () => _openImagePreview(
                                      _questionImageUrl(question),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(18),
                                      child: _buildQuestionImage(question),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...List.generate(question.options.length, (index) {
                              final selected = _selectedIndex == index;
                              final isCorrect = index == question.correctIndex;
                              final showResult = _selectedIndex != null;
                              final pending = _twoStep.isPending('${question.id}:$index');
                              final backgroundColor = pending
                                  ? TwoStepConfirm.pendingBackground
                                  : showResult
                                  ? isCorrect
                                        ? const Color(0xFFCFF0D9)
                                        : selected
                                        ? const Color(0xFFF4C5C5)
                                        : AppColors.surface
                                  : selected
                                  ? AppColors.surfaceTint
                                  : AppColors.surface;
                              final borderColor = pending ? TwoStepConfirm.pendingBorder : showResult
                                  ? isCorrect
                                        ? const Color(0xFF6CBF86)
                                        : selected
                                        ? const Color(0xFFDD6B6B)
                                        : AppColors.border.withValues(
                                            alpha: 0.72,
                                          )
                                  : selected
                                  ? AppColors.primary.withValues(alpha: 0.28)
                                  : AppColors.border.withValues(alpha: 0.72);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: TestMetrics.optionGap),
                                child: Material(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(TestMetrics.optionRadius),
                                  child: InkWell(
                                    onTap: locked
                                        ? () => _showLockedRestartModal()
                                        : _selectedIndex == null
                                        ? () {
                                            if (!_twoStep.tap('${question.id}:$index')) {
 setState(() {});
 return;
 }

                                            setState(() {
                                              _selectedIndex = index;
                                            });
                                            _saveAnswer(_currentIndex, index);
                                            if (_autoAdvanceEnabled &&
                                                _currentIndex <
                                                    questions.length - 1) {
                                              _advanceToNextQuestion();
                                            }
                                          }
                                        : null,
                                    borderRadius: BorderRadius.circular(TestMetrics.optionRadius),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      padding: TestMetrics.optionPadding,
                                      decoration: BoxDecoration(
                                        color: backgroundColor,
                                        borderRadius: BorderRadius.circular(TestMetrics.optionRadius),
                                        border: Border.all(color: borderColor),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: TestMetrics.optionBadge,
                                            height: TestMetrics.optionBadge,
                                            decoration: BoxDecoration(
                                              color: showResult && isCorrect
                                                  ? const Color(0xFF21A65B)
                                                  : showResult && selected
                                                  ? const Color(0xFFD64545)
                                                  : AppColors.surfaceSoft,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              showResult && isCorrect
                                                  ? Icons.check_rounded
                                                  : showResult && selected
                                                  ? Icons.close_rounded
                                                  : Icons.circle_outlined,
                                              size: 16,
                                              color:
                                                  showResult &&
                                                      (isCorrect || selected)
                                                  ? Colors.white
                                                  : AppColors.textSoft,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              question.options[index],
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                height: 1.3,
                                                fontWeight: FontWeight.w600,
                                                color: pending
? TwoStepConfirm.pendingText
: showResult && isCorrect
                                                    ? const Color(0xFF178343)
                                                    : showResult && selected
                                                    ? const Color(0xFFD64545)
                                                    : AppColors.text,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    QuestionExplanationFooter(
                      questionText: question.text,
                      correctAnswer:
                          question.correctIndex >= 0 &&
                              question.correctIndex < question.options.length
                          ? question.options[question.correctIndex]
                          : question.options.isNotEmpty
                          ? question.options.first
                          : '',
                      explanation: question.explanation,
                      audioUrl: question.audio,
                      onFinish: locked
                          ? () => _showLockedRestartModal()
                          : () => _finishNow(questions),
                      onRestart: _restartCurrentTest,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // Xom qiymat: QuestionNetworkImage o'zi ekran o'lchamiga mos variant (s/m/l) va kesh/zaxirani tanlaydi.
  String _questionImageUrl(TopicQuestion question) {
    final value = question.image.trim();
    return value.isEmpty ? defaultQuestionImageAsset : value;
  }

  Widget _buildQuestionImage(TopicQuestion question) {
    return TestQuestionImage(imageUrl: _questionImageUrl(question));
  }

  int? _answerFor(int index) {
    if (index < 0 || index >= _answers.length) return null;
    return _answers[index];
  }

  void _saveAnswer(int questionIndex, int answerIndex) {
    while (_answers.length <= questionIndex) {
      _answers.add(null);
    }
    _answers[questionIndex] = answerIndex;
    final questions = _loadedQuestions;
    if (questions != null) {
      _syncProgress(questions, silent: true);
    }
  }

  void _goToNextQuestion() {
    final questions = _loadedQuestions;
    if (questions == null || _currentIndex >= questions.length - 1) return;
    setState(() {
      _currentIndex += 1;
      _selectedIndex = _answerFor(_currentIndex);
    });
    _scrollCurrentQuestionIntoView();
  }

  void _goToPreviousQuestion() {
    if (_currentIndex <= 0) return;
    setState(() {
      _currentIndex -= 1;
      _selectedIndex = _answerFor(_currentIndex);
    });
    _scrollCurrentQuestionIntoView();
  }

  void _scrollCurrentQuestionIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentContext = _questionCardKey.currentContext;
      if (currentContext == null) return;
      Scrollable.ensureVisible(
        currentContext,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        alignment: 0.45,
      );
    });
  }

  void _restartCurrentTest() {
    setState(() {
      _poolSeed = _newPoolSeed();
      _answers.clear();
      _currentIndex = 0;
      _selectedIndex = null;
      _resultShown = false;
      _loadedQuestions = null;
      _questionsFuture = _loadQuestions();
    });
  }

  Future<void> _showLockedRestartModal() {
    return showTestLockedRestartSheet(
      context: context,
      title: 'Test tugadi',
      message: 'Bu test yakunlangan. Davom etish uchun uni qayta boshlang.',
      onRestart: () async => _restartCurrentTest(),
      restartLabel: 'Qayta boshlash',
    );
  }

  void _advanceToNextQuestion() {
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      _goToNextQuestion();
    });
  }

  Future<void> _finishNow(List<TopicQuestion> questions) async {
    if (_selectedIndex != null) {
      _saveAnswer(_currentIndex, _selectedIndex!);
    }

    final correct = _countCorrect(questions, _answers);
    final total = questions.length;
    final answered = _countAnswered(questions, _answers);
    final wrong = answered - correct;
    final unanswered = total - answered;
    final percent = total == 0 ? 0 : ((correct / total) * 100).round();
    await _syncProgress(questions);
    if (!_resultShown && mounted) {
      _resultShown = true;
      await _showResultModal(
        correct: correct,
        wrong: wrong,
        total: total,
        unanswered: unanswered,
        percent: percent,
      );
    }
  }

  Map<String, int> _answersByQuestionId(List<TopicQuestion> questions) {
    final payload = <String, int>{};
    for (var index = 0; index < questions.length; index++) {
      if (index >= _answers.length) continue;
      final answer = _answers[index];
      final questionId = questions[index].id.trim();
      if (answer != null && questionId.isNotEmpty) {
        payload[questionId] = answer;
      }
    }
    return payload;
  }

  Future<void> _syncProgress(
    List<TopicQuestion> questions, {
    bool silent = false,
  }) async {
    final payload = _answersByQuestionId(questions);
    if (payload.isEmpty) return;
    try {
      await ApiClient.saveCustomTestProgress(
        accessToken: _accessToken,
        testId: widget.ticket.id,
        answers: payload,
        seed: _poolSeed,
      );
    } on ApiException catch (error) {
      final refreshToken = widget.session.refreshToken;
      if (error.statusCode != 401 ||
          refreshToken == null ||
          refreshToken.isEmpty) {
        if (!silent && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                friendlyErrorMessage(
                  context,
                  error.message,
                  fallbackKey: 'load_failed',
                ),
              ),
            ),
          );
        }
        return;
      }
      final refreshed = await ApiClient.refresh(refreshToken);
      if (!mounted) return;
      final active = refreshed.copyWith(user: widget.session.user);
      setState(() {
        _accessToken = active.accessToken;
      });
      widget.onSessionUpdated?.call(active);
      await ApiClient.saveCustomTestProgress(
        accessToken: active.accessToken,
        testId: widget.ticket.id,
        answers: payload,
        seed: _poolSeed,
      );
    } catch (error) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyErrorMessage(context, error, fallbackKey: 'load_failed'),
            ),
          ),
        );
      }
    }
  }

  int _countCorrect(List<TopicQuestion> questions, List<int?> answers) {
    var correct = 0;
    for (var index = 0; index < questions.length; index++) {
      final answer = index < answers.length ? answers[index] : null;
      if (answer != null && answer == questions[index].correctIndex) {
        correct += 1;
      }
    }
    return correct;
  }

  Future<void> _showResultModal({
    required int correct,
    required int wrong,
    required int total,
    required int unanswered,
    required int percent,
  }) {
    return showQuestionResultModal(
      context: context,
      correct: correct,
      wrong: wrong,
      total: total,
      unanswered: unanswered,
      percent: percent,
      onClose: () {},
      popPageOnClose: true,
    );
  }

  int _countAnswered(List<TopicQuestion> questions, List<int?> answers) {
    var answered = 0;
    for (var index = 0; index < questions.length; index++) {
      if (index >= answers.length) continue;
      if (answers[index] != null) answered += 1;
    }
    return answered;
  }

  Future<void> _openImagePreview(String imageUrl) {
    final isAsset = imageUrl == 'assets/default.png';
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Preview',
      barrierColor: Colors.black.withValues(alpha: 0.84),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, animation, secondaryAnimation) {
        return SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: isAsset
                        ? Image.asset(imageUrl, fit: BoxFit.contain)
                        : QuestionNetworkImage(
                            rawImage: imageUrl,
                            fit: BoxFit.contain,
                            variant: ImageVariant.l,
                            placeholderBuilder: (context) => QuestionNetworkImage(
                              rawImage: imageUrl,
                              fit: BoxFit.contain,
                              variant: ImageVariant.m,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
        return FadeTransition(
          opacity: fade,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(fade),
            child: child,
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}

class _QuestionNavigator extends StatelessWidget {
  const _QuestionNavigator({
    required this.total,
    required this.currentIndex,
    required this.answeredStates,
    required this.correctAnswers,
    required this.onTap,
  });

  final int total;
  final int currentIndex;
  final List<int?> answeredStates;
  final List<int> correctAnswers;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: TestMetrics.navigatorHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: total,
        separatorBuilder: (context, index) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final answered =
              index < answeredStates.length && answeredStates[index] != null;
          final isCurrent = index == currentIndex;
          final isCorrect =
              answered && answeredStates[index] == correctAnswers[index];
          final backgroundColor = isCurrent
              ? const Color(0xFF1F4FD0)
              : answered
              ? isCorrect
                    ? const Color(0xFF21A65B)
                    : const Color(0xFFD64545)
              : AppColors.surfaceSoft;
          final borderColor = isCurrent
              ? const Color(0xFF7FA6FF)
              : answered
              ? isCorrect
                    ? const Color(0xFF5BC37E)
                    : const Color(0xFFE06A6A)
              : AppColors.border.withValues(alpha: 0.85);

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onTap(index),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: TestMetrics.navigatorItem,
                height: TestMetrics.navigatorItem,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isCurrent || answered
                        ? Colors.white
                        : AppColors.text,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDarkMode;
    return Material(
      color: isDark ? AppColors.surfaceSoft : AppColors.surface,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(Icons.settings_outlined, size: 22, color: AppColors.text),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final String buttonText;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.menu_book_rounded,
                color: AppColors.danger,
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 180,
              height: 48,
              child: FilledButton(
                onPressed: onPressed,
                child: Text(buttonText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
