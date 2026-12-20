import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import '../../core/markdown_math.dart';
import '../../core/math_text.dart';
import 'database.dart';
import 'models.dart';
import 'selection_data.dart' show getSubjectName, getPaperName;

class QbQuestionsScreen extends StatefulWidget {
  final Map<String, dynamic> extra;

  const QbQuestionsScreen({super.key, required this.extra});

  @override
  State<QbQuestionsScreen> createState() => _QbQuestionsScreenState();
}

class _QbQuestionsScreenState extends State<QbQuestionsScreen> {
  late Future<List<QbQuestion>> _futureQuestions;
  String _institute = '';
  Map<String, String> _filters = {};
  String _ordering = '';
  String _description = '';

  bool _showAnswers = false;
  final Map<int, int?> _selectedOptionIndexMap = {};
  List<QbQuestion> _currentQuestions = [];
  final Map<int, GlobalKey> _questionGlobalKeys = {};
  final ScrollController _scrollController = ScrollController();
  bool _isYearWise = false;

  @override
  void initState() {
    super.initState();
    _institute = widget.extra['institute'] ?? '';
    _description = widget.extra['description'] ?? '';
    _filters = Map<String, String>.from(widget.extra['filters'] ?? {});
    _ordering = widget.extra['ordering'] ?? '';

    _isYearWise = _filters.containsKey('session') &&
        !_filters.containsKey('subject') &&
        !_filters.containsKey('paper') &&
        !_filters.containsKey('chapter') &&
        !_filters.containsKey('topic');

    _futureQuestions = _loadQuestions();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<List<QbQuestion>> _loadQuestions() {
    // Uses exact same signature as the original OfflineQBDB.queryQuestions.
    return OfflineQBDB.instance.queryQuestions(
      institute: _institute,
      filters: _filters,
      ordering: _ordering,
    );
  }

  void _toggleAnswersVisibility() {
    final questions = _currentQuestions;
    if (questions.isEmpty) {
      setState(() => _showAnswers = !_showAnswers);
      return;
    }

    int targetIndex = 0;
    for (final q in questions) {
      final key = _questionGlobalKeys[q.id];
      if (key?.currentContext != null) {
        final renderBox = key!.currentContext!.findRenderObject() as RenderBox;
        if (renderBox.localToGlobal(Offset.zero).dy >= 0) {
          targetIndex = questions.indexOf(q);
          break;
        }
      }
    }

    setState(() => _showAnswers = !_showAnswers);
    _scrollToQuestion(questions[targetIndex]);
  }

  void _handleOptionTap(QbQuestion question, int optionIndex) {
    if (_showAnswers) return;
    if (_selectedOptionIndexMap[question.id] != null) return;
    setState(() => _selectedOptionIndexMap[question.id] = optionIndex);
    _scrollToQuestion(question);
  }

  void _scrollToQuestion(QbQuestion question) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final targetKey = _questionGlobalKeys[question.id];
      if (targetKey?.currentContext != null && _scrollController.hasClients) {
        Scrollable.ensureVisible(
          targetKey!.currentContext!,
          alignment: 0.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _showAiExplain(String text) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AiExplainSheet(
        explainText: text,
        bottomPadding: bottomPadding,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              floating: true,
              snap: true,
              pinned: false,
              automaticallyImplyLeading: false,
              title: _buildTopBarContent(),
              flexibleSpace: Container(color: Colors.white),
              toolbarHeight: 70,
            ),
            if (_isYearWise && _description.isNotEmpty)
              SliverToBoxAdapter(child: _buildDescriptionBox()),
            FutureBuilder<List<QbQuestion>>(
              future: _futureQuestions,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return SliverFillRemaining(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text('Error: ${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red)),
                      ),
                    ),
                  );
                }
                final questions = snapshot.data ?? [];
                _currentQuestions = questions;
                if (questions.isEmpty) {
                  return const SliverFillRemaining(
                    child: Center(child: Text('কোনো প্রশ্ন পাওয়া যায়নি')),
                  );
                }
                return _buildQuestionsSliver(questions);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDescriptionBox() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Text(
        _description,
        style: const TextStyle(
            fontSize: 14, color: Color(0xFF334155), height: 1.5),
      ),
    );
  }

  Widget _buildTopBarContent() {
    final subjectId = _filters['subject'] ?? '';
    final paperId = _filters['paper'] ?? '';
    final chapter = _filters['chapter'] ?? '';
    final session = _filters['session'] ?? '';
    final shift = _filters['shift'] ?? '';

    final subTitleParts = <String>[];
    if (subjectId.isNotEmpty) subTitleParts.add(getSubjectName(subjectId));
    if (paperId.isNotEmpty) subTitleParts.add(getPaperName(paperId));
    if (chapter.isNotEmpty) subTitleParts.add(chapter);
    if (session.isNotEmpty) subTitleParts.add(session);
    if (shift.isNotEmpty) subTitleParts.add(shift);
    final subTitle = subTitleParts.join(' · ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
                color: Colors.white,
              ),
              child: const Center(
                child: FaIcon(FontAwesomeIcons.arrowLeft,
                    size: 14, color: Color(0xFF475569)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$_institute প্রশ্ন ব্যাংক',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Color(0xFF1E293B)),
                  overflow: TextOverflow.ellipsis,
                ),
                if (subTitle.isNotEmpty)
                  Text(subTitle,
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF64748B)),
                      overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _toggleAnswersVisibility,
            child: FaIcon(
              _showAnswers ? FontAwesomeIcons.eyeSlash : FontAwesomeIcons.eye,
              size: 20,
              color: const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionsSliver(List<QbQuestion> questions) {
    const double bottomSpacing = 100.0;
    for (final q in questions) {
      _questionGlobalKeys.putIfAbsent(q.id, () => GlobalKey());
    }

    if (_ordering.isEmpty) {
      return SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (index < questions.length) {
              return _buildQuestionCard(questions[index], index);
            }
            return const SizedBox(height: bottomSpacing);
          },
          childCount: questions.length + 1,
        ),
      );
    }

    final Map<String, List<QbQuestion>> grouped = {};
    for (final q in questions) {
      String key;
      switch (_ordering) {
        case 'chapter':
          key = q.chapter;
          break;
        case 'topic':
          key = q.topic;
          break;
        case 'subject':
          key = getSubjectName(q.subject);
          break;
        default:
          key = 'Other';
      }
      grouped.putIfAbsent(key, () => []).add(q);
    }

    final children = <Widget>[];
    int globalIndex = 0;
    for (final entry in grouped.entries) {
      children.add(_buildSectionHeader(entry.key, entry.value.length));
      for (final q in entry.value) {
        children.add(_buildQuestionCard(q, globalIndex++));
      }
    }
    children.add(const SizedBox(height: bottomSpacing));

    return SliverList(delegate: SliverChildListDelegate(children));
  }

  Widget _buildSectionHeader(String title, int count) {
    return Container(
      margin: const EdgeInsets.only(bottom: 1.5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const FaIcon(FontAwesomeIcons.layerGroup,
              size: 16, color: Color(0xFF6366F1)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              '$title ($count)',
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: Color(0xFF1E293B)),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Text(text,
          style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
    );
  }

  Widget _buildQuestionCard(QbQuestion q, int index) {
    final labels = ["ক", "খ", "গ", "ঘ", "ঙ", "চ", "ছ", "জ", "ঝ", "ঞ"];
    final repeatedText =
        (q.repeated != null && q.repeated!.isNotEmpty) ? q.repeated! : null;
    final selectedOptionIdx = _selectedOptionIndexMap[q.id];
    final showExplanation = _showAnswers || (selectedOptionIdx != null);

    return Container(
      key: _questionGlobalKeys[q.id],
      margin: const EdgeInsets.only(bottom: 1.5),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFC),
        border: Border.all(color: const Color(0xFFE9EEF3), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MathTextWidget(
            rawText: '${index + 1}. ${q.question}',
            textStyle: const TextStyle(
              fontSize: 17,
              color: Color(0xFF0F172A),
              fontWeight: FontWeight.w500,
              height: 1.6,
            ),
          ),
          if (q.session.isNotEmpty ||
              (q.shift != null && q.shift!.isNotEmpty)) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (q.session.isNotEmpty) _buildInfoPill(q.session),
                  if (q.session.isNotEmpty &&
                      q.shift != null &&
                      q.shift!.isNotEmpty)
                    const SizedBox(width: 5),
                  if (q.shift != null && q.shift!.isNotEmpty)
                    _buildInfoPill(q.shift!),
                ],
              ),
            ),
          ],
          if (q.options.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...q.options.asMap().entries.map((entry) {
              final optIndex = entry.key;
              final opt = entry.value;

              Color bgColor;
              Color borderColor;
              Widget? trailing;

              if (_showAnswers) {
                bgColor = opt.isCorrect
                    ? const Color(0xFFA8F0D4)
                    : const Color(0xFFF4F7FC);
                borderColor = opt.isCorrect
                    ? const Color(0xFF4FD1A5)
                    : const Color(0xFFE2E8F0);
              } else {
                if (selectedOptionIdx == null) {
                  bgColor = const Color(0xFFF4F7FC);
                  borderColor = const Color(0xFFE2E8F0);
                } else if (optIndex == selectedOptionIdx) {
                  if (opt.isCorrect) {
                    bgColor = const Color(0xFFA8F0D4);
                    borderColor = const Color(0xFF4FD1A5);
                    trailing = Lottie.asset('assets/lottie/marks_up.json',
                        width: 36, height: 36, repeat: false);
                  } else {
                    bgColor = const Color(0xFFFEE2E2);
                    borderColor = Colors.red;
                    trailing = Lottie.asset('assets/lottie/marks_down.json',
                        width: 36, height: 36, repeat: false);
                  }
                } else {
                  if (opt.isCorrect) {
                    bgColor = const Color(0xFFA8F0D4);
                    borderColor = const Color(0xFF4FD1A5);
                  } else {
                    bgColor = const Color(0xFFF4F7FC);
                    borderColor = const Color(0xFFE2E8F0);
                  }
                }
              }

              final isSelectedInPractice = !_showAnswers &&
                  selectedOptionIdx != null &&
                  selectedOptionIdx == optIndex;

              return GestureDetector(
                onTap: () {
                  if (!_showAnswers) _handleOptionTap(q, optIndex);
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelectedInPractice
                                ? Colors.black
                                : const Color(0xFFCBD5E0),
                          ),
                          color: isSelectedInPractice
                              ? Colors.black
                              : Colors.white,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          labels[optIndex],
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: isSelectedInPractice ? Colors.white : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: MathTextWidget(
                          rawText: opt.optionsText,
                          textStyle: const TextStyle(
                              fontSize: 14, color: Color(0xFF1E293B)),
                        ),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(width: 8),
                        trailing,
                      ],
                    ],
                  ),
                ),
              );
            }),
          ],
          if (showExplanation &&
              q.explanation != null &&
              q.explanation!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFD1E9FF)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      FaIcon(FontAwesomeIcons.lightbulb,
                          size: 14, color: Color(0xFF64748B)),
                      SizedBox(width: 6),
                      Text('ব্যাখ্যা:',
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B))),
                    ],
                  ),
                  const SizedBox(height: 5),
                  MathTextWidget(
                    rawText: q.explanation!,
                    textStyle: const TextStyle(
                        fontSize: 14, color: Color(0xFF1E293B)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (repeatedText != null)
                Container(
                  constraints: const BoxConstraints(maxWidth: 120),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F3F7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FaIcon(FontAwesomeIcons.rotate,
                          size: 11, color: Colors.grey.shade500),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(repeatedText,
                            style: const TextStyle(
                                fontSize: 11.5, color: Color(0xFF4A5568)),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              const Spacer(),
              if (q.aiExplain != null && q.aiExplain!.isNotEmpty)
                IconButton(
                  onPressed: () => _showAiExplain(q.aiExplain!),
                  icon: const Icon(Icons.auto_awesome, color: Colors.purple),
                  iconSize: 18,
                  padding: const EdgeInsets.all(4),
                  tooltip: 'AI ব্যাখ্যা',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------- AI Sheet ----------
class _AiExplainSheet extends StatefulWidget {
  final String explainText;
  final double bottomPadding;

  const _AiExplainSheet({
    required this.explainText,
    required this.bottomPadding,
  });

  @override
  State<_AiExplainSheet> createState() => _AiExplainSheetState();
}

class _AiExplainSheetState extends State<_AiExplainSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveController;
  Timer? _textTimer;
  Timer? _doneTimer;
  int _currentTextIndex = 0;
  bool _showContent = false;

  final List<String> _keywords = [];
  static const List<String> _keywordPool = [
    "Thinking",
    "Defining the scope",
    "Analysing problem",
    "Explain step by step",
    "Admission approach",
    "Admission strategy",
    "Thinking the context",
  ];

  @override
  void initState() {
    super.initState();
    final rng = Random();
    _keywords.add(_keywordPool[rng.nextInt(_keywordPool.length)]);
    _keywords.add(_keywordPool[rng.nextInt(_keywordPool.length)]);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _textTimer = Timer.periodic(const Duration(milliseconds: 1000), (_) {
      if (!_showContent) {
        setState(() => _currentTextIndex = (_currentTextIndex + 1) % 2);
      }
    });

    _doneTimer = Timer(const Duration(seconds: 2), () {
      _textTimer?.cancel();
      if (mounted) setState(() => _showContent = true);
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
    _textTimer?.cancel();
    _doneTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: widget.bottomPadding + 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 45,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('AI ব্যাখ্যা',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              if (!_showContent)
                Expanded(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                            left: 16, right: 16, top: 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _WaterWaveText(
                            text: _keywords[_currentTextIndex],
                            waveController: _waveController,
                          ),
                        ),
                      ),
                      const Expanded(child: SizedBox.shrink()),
                    ],
                  ),
                )
              else
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(
                        left: 16, right: 16, bottom: 24),
                    child: MarkdownMathWidget(
                      rawMarkdownData: widget.explainText,
                      baseTextStyle: const TextStyle(
                          fontSize: 15, height: 1.6, color: Colors.black87),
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

class _WaterWaveText extends StatelessWidget {
  final String text;
  final AnimationController waveController;

  const _WaterWaveText({required this.text, required this.waveController});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: AnimatedBuilder(
        key: ValueKey(text),
        animation: waveController,
        builder: (context, child) {
          final slide = waveController.value;
          return ShaderMask(
            shaderCallback: (bounds) {
              final width = bounds.width;
              final left = -width + (width * 2 * slide);
              return LinearGradient(
                colors: [
                  Colors.transparent,
                  Colors.white.withValues(alpha: 0.65),
                  Colors.transparent,
                ],
                stops: const [0.35, 0.5, 0.65],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ).createShader(Rect.fromLTWH(left, 0, width, bounds.height));
            },
            blendMode: BlendMode.srcATop,
            child: child!,
          );
        },
        child: Text(
          text,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w500, color: Colors.black),
        ),
      ),
    );
  }
}