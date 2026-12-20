import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../core/math_text.dart';
import '../question_bank/database.dart';
import '../question_bank/models.dart';
import '../question_bank/selection_data.dart';
import 'exam_models.dart';

class ExamSelectionScreen extends StatefulWidget {
  const ExamSelectionScreen({super.key});

  @override
  State<ExamSelectionScreen> createState() => _ExamSelectionScreenState();
}

class _ExamSelectionScreenState extends State<ExamSelectionScreen> {
  int _currentStep = 1;

  // Step 1 — subject
  Subject? _selectedSubject;

  // Step 2 — chapters
  final Set<String> _selectedChapters = {};

  // Step 3 — config
  String? _selectedInstitute;
  late TextEditingController _questionCountController;
  late TextEditingController _timeController;
  bool _negativeMarking = true;
  bool _starting = false;

  // Step 3 — live availability
  List<String> _institutes = [];
  int? _availableCount;
  bool _loadingCount = false;

  static const int _minQuestions = 5;
  static const int _maxQuestions = 200;
  static const int _minMinutes = 1;
  static const int _maxMinutes = 180;

  @override
  void initState() {
    super.initState();
    _questionCountController = TextEditingController(text: '25');
    _timeController = TextEditingController(text: '25');
    _loadInstitutes();
  }

  @override
  void dispose() {
    _questionCountController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _loadInstitutes() async {
    try {
      final list = await OfflineQBDB.instance.getDistinctInstitutes();
      if (mounted) setState(() => _institutes = list);
    } catch (_) {}
  }

  Future<int> _countMatching(String institute) async {
    if (_selectedSubject == null) return 0;
    try {
      final all = await OfflineQBDB.instance.queryQuestions(
        institute: institute,
        filters: {'subject': _selectedSubject!.id},
      );
      if (_selectedChapters.isEmpty) return all.length;
      return all.where((q) => _selectedChapters.contains(q.chapter)).length;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _onInstituteChanged(String institute) async {
    setState(() {
      _selectedInstitute = institute;
      _availableCount = null;
      _loadingCount = true;
    });
    final count = await _countMatching(institute);
    if (!mounted) return;
    if (_selectedInstitute == institute) {
      setState(() {
        _availableCount = count;
        _loadingCount = false;
      });
    }
  }

  void _handleBack() {
    if (_currentStep == 1) {
      context.go('/home');
    } else {
      setState(() => _currentStep--);
    }
  }

  bool get _canProceedFromStep1 => _selectedSubject != null;

  bool get _canProceedFromStep2 => _selectedSubject != null;

  bool get _canStart {
    if (_selectedSubject == null) return false;
    if (_selectedInstitute == null) return false;
    if (_loadingCount) return false;
    if (_availableCount == null || _availableCount == 0) return false;
    final qCount = int.tryParse(_questionCountController.text.trim());
    final time = int.tryParse(_timeController.text.trim());
    if (qCount == null || qCount < _minQuestions) return false;
    if (time == null || time < _minMinutes || time > _maxMinutes) {
      return false;
    }
    return true;
  }

  Future<void> _startExam() async {
    if (!_canStart || _starting) return;

    final institute = _selectedInstitute!;
    final subject = _selectedSubject!;
    final qCount = int.parse(_questionCountController.text.trim());
    final time = int.parse(_timeController.text.trim());

    setState(() => _starting = true);

    try {
      // 1. Load all questions for institute + subject
      final all = await OfflineQBDB.instance.queryQuestions(
        institute: institute,
        filters: {'subject': subject.id},
      );

      // 2. Client-side chapter filter (supports multiple chapters)
      final filtered = _selectedChapters.isEmpty
          ? List<QbQuestion>.from(all)
          : all.where((q) => _selectedChapters.contains(q.chapter)).toList();

      if (filtered.isEmpty) {
        _showError('এই সিলেকশনে কোনো প্রশ্ন পাওয়া যায়নি');
        return;
      }

      // 3. Shuffle and take N
      filtered.shuffle();
      final take = qCount > filtered.length ? filtered.length : qCount;
      final selected = filtered.take(take).toList();

      // 4. Build session
      final session = ExamSession(
        questions: selected,
        startedAt: DateTime.now(),
        durationSeconds: time * 60,
        negativeMarking: _negativeMarking,
        penaltyPerWrong: 0.25,
      );

      if (!mounted) return;
      context.push('/exam/face', extra: {'session': session});
    } catch (e) {
      _showError('পরীক্ষা শুরু করতে সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F2F5),
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildProgressBar(),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _currentStep == 1
                      ? _buildStep1()
                      : _currentStep == 2
                          ? _buildStep2()
                          : _buildStep3(),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          IconButton(
            onPressed: _handleBack,
            icon: const FaIcon(FontAwesomeIcons.arrowLeft,
                size: 18, color: Color(0xFF1F2937)),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              _currentStep == 1
                  ? 'বিষয় সিলেক্ট করো'
                  : _currentStep == 2
                      ? 'অধ্যায় সিলেক্ট করো'
                      : 'পরীক্ষা সেটআপ',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F2937),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Row(
      children: List.generate(3, (i) {
        final isActive = _currentStep == i + 1;
        final isDone = _currentStep > i + 1;
        return Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 6,
            margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
            decoration: BoxDecoration(
              color: isDone || isActive
                  ? const Color(0xFF10B981)
                  : const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }),
    );
  }

  // ────────────────────── STEP 1: Subject ──────────────────────
  Widget _buildStep1() {
    return SingleChildScrollView(
      key: const ValueKey('step1'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'কোন বিষয়ের পরীক্ষা দিতে চাও?',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 14),
          ...allSubjects.map(_buildSubjectTile),
        ],
      ),
    );
  }

  Widget _buildSubjectTile(Subject subject) {
    final isSelected = _selectedSubject?.id == subject.id;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedSubject = subject;
          _selectedChapters.clear();
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? subject.bgColor : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? subject.color : const Color(0xFFE5E7EB),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: subject.color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child:
                  Center(child: FaIcon(subject.icon, size: 20, color: subject.color)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subject.name,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${subject.papers.length}টি পত্র · ${subject.papers.expand((p) => p.chapters).length}টি অধ্যায়',
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded,
                  color: subject.color, size: 24),
          ],
        ),
      ),
    );
  }

  // ────────────────────── STEP 2: Chapters ──────────────────────
  Widget _buildStep2() {
    final subject = _selectedSubject!;
    return SingleChildScrollView(
      key: const ValueKey('step2'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${subject.name} — অধ্যায় সিলেক্ট করো',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B)),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    if (_selectedChapters.length ==
                        subject.papers
                            .expand((p) => p.chapters)
                            .length) {
                      _selectedChapters.clear();
                    } else {
                      _selectedChapters
                        ..clear()
                        ..addAll(subject.papers
                            .expand((p) => p.chapters)
                            .map((c) => c.name));
                    }
                  });
                },
                child: Text(
                  _selectedChapters.length ==
                          subject.papers.expand((p) => p.chapters).length
                      ? 'সব বাদ দাও'
                      : 'সব সিলেক্ট করো',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'কোনো অধ্যায় সিলেক্ট না করলে পুরো বিষয়ের প্রশ্ন আসবে।',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 14),
          ...subject.papers.map((paper) => _buildPaperGroup(paper)),
        ],
      ),
    );
  }

  Widget _buildPaperGroup(Paper paper) {
    final allSelected = paper.chapters
        .every((c) => _selectedChapters.contains(c.name));
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                if (allSelected) {
                  for (final c in paper.chapters) {
                    _selectedChapters.remove(c.name);
                  }
                } else {
                  for (final c in paper.chapters) {
                    _selectedChapters.add(c.name);
                  }
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      paper.name,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B)),
                    ),
                  ),
                  Icon(
                    allSelected
                        ? Icons.check_circle_rounded
                        : Icons.check_circle_outline_rounded,
                    color: allSelected
                        ? const Color(0xFF10B981)
                        : const Color(0xFFCBD5E1),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          ...paper.chapters.map((chapter) {
            final isSelected = _selectedChapters.contains(chapter.name);
            return InkWell(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedChapters.remove(chapter.name);
                  } else {
                    _selectedChapters.add(chapter.name);
                  }
                });
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF10B981)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF10B981)
                              : const Color(0xFFCBD5E1),
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(Icons.check,
                              size: 14, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: MathTextWidget(
                        rawText: chapter.name,
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF334155),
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
    );
  }

  // ────────────────────── STEP 3: Config ──────────────────────
  Widget _buildStep3() {
    return SingleChildScrollView(
      key: const ValueKey('step3'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Institute selection
          const Text(
            'ইনস্টিটিউট সিলেক্ট করো',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 10),
          if (_institutes.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'কোনো ইনস্টিটিউট পাওয়া যায়নি।\nassets/questionbank/ এ *.json.gz ফাইল রাখুন।',
                style: TextStyle(fontSize: 13, color: Color(0xFF92400E)),
              ),
            )
          else
            ..._institutes.map(_buildInstituteTile),

          const SizedBox(height: 8),

          // Question count + time
          Row(
            children: [
              Expanded(
                child: _buildConfigField(
                  label: 'প্রশ্ন সংখ্যা',
                  controller: _questionCountController,
                  unit: 'টি',
                  hint: '$_minQuestions - $_maxQuestions',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildConfigField(
                  label: 'সময়',
                  controller: _timeController,
                  unit: 'মিনিট',
                  hint: '$_minMinutes - $_maxMinutes',
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Negative marking toggle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'নেগেটিভ মার্কিং',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B)),
                      ),
                      Text(
                        _negativeMarking
                            ? 'প্রতি ভুলে ০.২৫ মার্ক কাটা যাবে'
                            : 'নেগেটিভ মার্কিং বন্ধ',
                        style: TextStyle(
                          fontSize: 12,
                          color: _negativeMarking
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _negativeMarking,
                  onChanged: (v) => setState(() => _negativeMarking = v),
                  activeColor: const Color(0xFF10B981),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Availability banner
          if (_selectedInstitute != null) _buildAvailabilityBanner(),
        ],
      ),
    );
  }

  Widget _buildInstituteTile(String institute) {
    final isSelected = _selectedInstitute == institute;
    return GestureDetector(
      onTap: () => _onInstituteChanged(institute),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE6F7F0) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF10B981)
                : const Color(0xFFE5E7EB),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF10B981)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  institute.isNotEmpty ? institute[0] : '?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isSelected
                        ? Colors.white
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                institute,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? const Color(0xFF065F46)
                      : const Color(0xFF1E293B),
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF10B981), size: 22),
          ],
        ),
      ),
    );
  }

  Widget _buildConfigField({
    required String label,
    required TextEditingController controller,
    required String unit,
    required String hint,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569)),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B)),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      hintText: hint,
                      hintStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF94A3B8)),
                    ),
                  ),
                ),
                Text(unit,
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilityBanner() {
    if (_loadingCount) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFBFDBFE)),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text('প্রশ্ন সংখ্যা গণনা করা হচ্ছে...',
                style: TextStyle(fontSize: 13, color: Color(0xFF1E40AF))),
          ],
        ),
      );
    }
    if (_availableCount == null) return const SizedBox.shrink();

    final ok = _availableCount! > 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ok ? const Color(0xFFE6F7F0) : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: ok ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            color: ok ? const Color(0xFF059669) : const Color(0xFFDC2626),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ok
                  ? 'এই সিলেকশনে ${_availableCount!} টি প্রশ্ন পাওয়া গেছে'
                  : 'এই সিলেকশনে কোনো প্রশ্ন পাওয়া যায়নি',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ok
                    ? const Color(0xFF065F46)
                    : const Color(0xFF991B1B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ────────────────────── Bottom bar ──────────────────────
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: _currentStep == 1
            ? _buildNextButton(
                label: 'অধ্যায় সিলেক্ট করো',
                enabled: _canProceedFromStep1,
                onTap: () => setState(() => _currentStep = 2),
              )
            : _currentStep == 2
                ? _buildNextButton(
                    label: 'পরীক্ষা সেটআপ',
                    enabled: _canProceedFromStep2,
                    onTap: () => setState(() => _currentStep = 3),
                  )
                : _buildNextButton(
                    label: _starting ? 'লোড হচ্ছে...' : 'পরীক্ষা শুরু করি',
                    enabled: _canStart && !_starting,
                    onTap: _startExam,
                    loading: _starting,
                  ),
      ),
    );
  }

  Widget _buildNextButton({
    required String label,
    required bool enabled,
    required VoidCallback onTap,
    bool loading = false,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: enabled ? onTap : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF10B981),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFCBD5E1),
          disabledForegroundColor: Colors.white70,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : Text(label,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700)),
      ),
    );
  }
}