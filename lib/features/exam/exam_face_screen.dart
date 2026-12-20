import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/math_text.dart';
import '../../core/streak_service.dart';
import 'exam_models.dart';

class ExamFaceScreen extends StatefulWidget {
  final ExamSession session;
  const ExamFaceScreen({super.key, required this.session});

  @override
  State<ExamFaceScreen> createState() => _ExamFaceScreenState();
}

class _ExamFaceScreenState extends State<ExamFaceScreen> {
  final Map<int, int?> _answers = {};
  Timer? _ticker;
  bool _submitted = false;
  bool _dialogOpen = false;

  static const _labels = ["ক", "খ", "গ", "ঘ", "ঙ", "চ", "ছ", "জ", "ঝ", "ঞ"];

  @override
  void initState() {
    super.initState();
    _startTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  // ──────────────────────────────────────────────────────────
  // Ticker — 1 s interval
  // ──────────────────────────────────────────────────────────
  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitted) return;
      if (widget.session.remainingSeconds <= 0) {
        _ticker?.cancel();
        // If the confirm dialog is open, wait for the user to
        // dismiss it. `_confirmSubmit` will auto-submit on
        // dismissal if the timer has expired.
        if (!_dialogOpen) {
          _submit(auto: true);
        }
      } else {
        setState(() {});
      }
    });
  }

  // ──────────────────────────────────────────────────────────
  // Confirm dialog (Submit button tapped by user)
  // ──────────────────────────────────────────────────────────
  Future<void> _confirmSubmit() async {
    if (_submitted || _dialogOpen) return;

    final answered = _answers.length;
    final total = widget.session.questions.length;
    final skipped = total - answered;

    _dialogOpen = true;
    bool? shouldSubmit;
    try {
      shouldSubmit = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('পরীক্ষা জমা দিতে চান?'),
          content: Text(
            'উত্তর দেওয়া হয়েছে: $answered/$total\n'
            'স্কিপ করা হয়েছে: $skipped\n\n'
            'একবার জমা দিলে আর পরিবর্তন করা যাবে না।',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('না'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
              ),
              child: const Text('হ্যাঁ, জমা দাও'),
            ),
          ],
        ),
      );
    } finally {
      _dialogOpen = false;
    }

    if (!mounted) return;
    if (_submitted) return;

    if (shouldSubmit == true) {
      await _submit();
    } else if (widget.session.remainingSeconds <= 0) {
      // Timer expired while the dialog was open. Auto-submit now
      // that the user has dismissed it.
      await _submit(auto: true);
    }
  }

  // ──────────────────────────────────────────────────────────
  // Actual submission (only reached when NO dialog is open)
  // ──────────────────────────────────────────────────────────
  Future<void> _submit({bool auto = false}) async {
    if (_submitted) return;
    if (_dialogOpen) {
      // Safety: if somehow reached with dialog open, bail.
      // Ticker path already guards this, but keep the invariant.
      return;
    }
    setState(() => _submitted = true);
    _ticker?.cancel();

    final timeTaken = widget.session.elapsedSeconds;
    final result = ExamResult.calculate(
      session: widget.session,
      userAnswers: _answers,
      timeTakenSeconds: timeTaken,
    );

    // Record streak (fire-and-forget)
    // ignore: unawaited_futures
    LocalStreakService.recordActivity();

    if (!mounted) return;
    context.pushReplacement(
      '/exam/result',
      extra: {'result': result},
    );
  }

  // ──────────────────────────────────────────────────────────
  // Leave-exam confirmation
  // ──────────────────────────────────────────────────────────
  Future<bool> _onWillPop() async {
    if (_submitted) return true;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('পরীক্ষা ছেড়ে দিতে চান?'),
        content: const Text('আপনার সব উত্তর হারিয়ে যাবে।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('থাকো'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('ছেড়ে দাও'),
          ),
        ],
      ),
    );
    return shouldLeave ?? false;
  }

  String _fmt(int s) {
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.session.remainingSeconds;
    final total = widget.session.questions.length;
    final answered = _answers.length;
    final isUrgent = remaining < 60;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await _onWillPop();
        if (ok && mounted) context.go('/home');
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        body: SafeArea(
          child: Column(
            children: [
              // ── Top bar ──
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () async {
                        final ok = await _onWillPop();
                        if (ok && mounted) context.go('/home');
                      },
                      icon: const Icon(Icons.close_rounded,
                          color: Color(0xFF1E293B)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$answered/$total',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          Text(
                            'উত্তর দেওয়া হয়েছে',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isUrgent
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFE6F7F0),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isUrgent
                              ? const Color(0xFFFCA5A5)
                              : const Color(0xFF86EFAC),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_rounded,
                            size: 16,
                            color: isUrgent
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF059669),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _fmt(remaining),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: isUrgent
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF065F46),
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Questions ──
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  itemCount: total,
                  itemBuilder: (_, i) =>
                      _buildQuestionCard(widget.session.questions[i], i),
                ),
              ),

              // ── Bottom submit ──
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitted ? null : _confirmSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        _submitted ? 'জমা হচ্ছে...' : 'পরীক্ষা জমা দাও',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700),
                      ),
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

  Widget _buildQuestionCard(dynamic q, int index) {
    final selectedId = _answers[q.id];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF6366F1),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MathTextWidget(
                    rawText: q.question,
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF0F172A),
                      height: 1.55,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...q.options.asMap().entries.map((entry) {
              final idx = entry.key;
              final opt = entry.value;
              final isSelected = selectedId == opt.id;
              return GestureDetector(
                onTap: () {
                  if (_submitted) return;
                  setState(() => _answers[q.id] = opt.id);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF6366F1).withValues(alpha: 0.08)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF6366F1)
                          : const Color(0xFFE2E8F0),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? const Color(0xFF6366F1)
                              : Colors.white,
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF6366F1)
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _labels[idx],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MathTextWidget(
                          rawText: opt.optionsText,
                          textStyle: TextStyle(
                            fontSize: 14,
                            color: isSelected
                                ? const Color(0xFF4338CA)
                                : const Color(0xFF1E293B),
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}