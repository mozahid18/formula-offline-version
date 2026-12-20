import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../core/markdown_math.dart';
import '../../core/math_text.dart';
import '../home/home_screen.dart' show localStreakProvider;
import 'exam_models.dart';

class ExamResultScreen extends ConsumerStatefulWidget {
  final ExamResult result;
  const ExamResultScreen({super.key, required this.result});

  @override
  ConsumerState<ExamResultScreen> createState() => _ExamResultScreenState();
}

class _ExamResultScreenState extends ConsumerState<ExamResultScreen> {
  String _filter = 'all';
  static const _labels = ["ক", "খ", "গ", "ঘ", "ঙ", "চ", "ছ", "জ", "ঝ", "ঞ"];
  bool _navigating = false;

  Future<void> _navigateHome() async {
    if (_navigating) return;
    _navigating = true;
    ref.invalidate(localStreakProvider);
    try {
      await ref.read(localStreakProvider.future);
    } catch (e) {
      debugPrint('Streak refresh failed: $e');
    }
    if (!mounted) return;
    context.go('/home');
  }

  List<QuestionResult> get _filtered {
    switch (_filter) {
      case 'correct':
        return widget.result.questionResults
            .where((r) => r.isCorrect)
            .toList();
      case 'wrong':
        return widget.result.questionResults
            .where((r) => !r.isCorrect && !r.isSkipped)
            .toList();
      case 'skipped':
        return widget.result.questionResults
            .where((r) => r.isSkipped)
            .toList();
      default:
        return widget.result.questionResults;
    }
  }

  void _showAiExplain(String text) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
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
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: MarkdownMathWidget(
                    rawMarkdownData: text,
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

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final score = r.finalScore;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _navigateHome();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                backgroundColor: const Color(0xFFF0F4F8),
                elevation: 0,
                pinned: true,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded,
                      color: Color(0xFF1E293B)),
                  onPressed: _navigateHome,
                ),
                title: const Text(
                  'পরীক্ষার ফলাফল',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B)),
                ),
              ),
              SliverToBoxAdapter(child: _buildScoreCard(r, score)),
              SliverToBoxAdapter(child: _buildStatsRow(r)),
              SliverToBoxAdapter(child: _buildFilterTabs(r)),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _buildQuestionCard(_filtered[i], i),
                  childCount: _filtered.length,
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _navigateHome,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: const Text('হোমে ফিরে যাও',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScoreCard(ExamResult r, double score) {
    final isPassing = score >= 50;
    final scoreColor =
        isPassing ? const Color(0xFF10B981) : const Color(0xFFF59E0B);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPassing
              ? [const Color(0xFF10B981), const Color(0xFF059669)]
              : [const Color(0xFFF59E0B), const Color(0xFFD97706)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: scoreColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'আপনার স্কোর',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                score.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 4),
              const Text(
                '%',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isPassing ? '🎉 চমৎকার!' : 'আরও চেষ্টা করো',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(ExamResult r) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: _statCard(
              icon: Icons.check_circle_rounded,
              color: const Color(0xFF10B981),
              label: 'সঠিক',
              value: '${r.correctCount}',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _statCard(
              icon: Icons.cancel_rounded,
              color: const Color(0xFFEF4444),
              label: 'ভুল',
              value: '${r.wrongCount}',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _statCard(
              icon: Icons.remove_circle_rounded,
              color: const Color(0xFF64748B),
              label: 'স্কিপ',
              value: '${r.skippedCount}',
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs(ExamResult r) {
    final tabs = [
      ('all', 'সব', r.totalQuestions, null),
      ('correct', 'সঠিক', r.correctCount, const Color(0xFF10B981)),
      ('wrong', 'ভুল', r.wrongCount, const Color(0xFFEF4444)),
      ('skipped', 'স্কিপ', r.skippedCount, const Color(0xFF64748B)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: tabs.map((t) {
          final (key, label, count, dot) = t;
          final active = _filter == key;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _filter = key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF4A5568) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: active
                        ? const Color(0xFF4A5568)
                        : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (dot != null) ...[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                            color: dot, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      '$label ($count)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: active
                            ? Colors.white
                            : const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQuestionCard(QuestionResult qr, int index) {
    final q = qr.question;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: qr.isCorrect
                        ? const Color(0xFF10B981).withValues(alpha: 0.15)
                        : qr.isSkipped
                            ? const Color(0xFF64748B).withValues(alpha: 0.15)
                            : const Color(0xFFEF4444).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: qr.isCorrect
                          ? const Color(0xFF059669)
                          : qr.isSkipped
                              ? const Color(0xFF475569)
                              : const Color(0xFFDC2626),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MathTextWidget(
                    rawText: q.question,
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...q.options.asMap().entries.map((entry) {
              final idx = entry.key;
              final opt = entry.value;
              final isSelected = qr.selectedOptionId == opt.id;
              final isCorrect = opt.isCorrect;

              Color bg = const Color(0xFFF8FAFC);
              Color border = const Color(0xFFE2E8F0);
              Color textColor = const Color(0xFF1E293B);
              Widget? trailing;

              if (isCorrect) {
                bg = const Color(0xFFD1FAE5);
                border = const Color(0xFF6EE7B7);
                textColor = const Color(0xFF065F46);
                trailing = const Icon(Icons.check_circle_rounded,
                    color: Color(0xFF059669), size: 18);
              } else if (isSelected) {
                bg = const Color(0xFFFEE2E2);
                border = const Color(0xFFFCA5A5);
                textColor = const Color(0xFF991B1B);
                trailing = const Icon(Icons.cancel_rounded,
                    color: Color(0xFFDC2626), size: 18);
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                        border: Border.all(
                            color: const Color(0xFFCBD5E1)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _labels[idx],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MathTextWidget(
                        rawText: opt.optionsText,
                        textStyle: TextStyle(
                            fontSize: 13,
                            color: textColor,
                            fontWeight: isSelected || isCorrect
                                ? FontWeight.w600
                                : FontWeight.w400),
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      trailing,
                    ],
                  ],
                ),
              );
            }),
            if (q.explanation != null && q.explanation!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.lightbulb_rounded,
                            size: 14, color: Color(0xFF3B82F6)),
                        SizedBox(width: 6),
                        Text('ব্যাখ্যা',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E40AF))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    MathTextWidget(
                      rawText: q.explanation!,
                      textStyle: const TextStyle(
                          fontSize: 13, color: Color(0xFF1E293B)),
                    ),
                  ],
                ),
              ),
            ],
            if (q.aiExplain != null && q.aiExplain!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: () => _showAiExplain(q.aiExplain!),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E8FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome,
                            size: 14, color: Color(0xFF9333EA)),
                        SizedBox(width: 6),
                        Text('AI ব্যাখ্যা',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF9333EA))),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}