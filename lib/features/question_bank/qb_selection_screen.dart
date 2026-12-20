import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../core/math_text.dart';
import 'database.dart';
import 'selection_data.dart';

class QbSelectionScreen extends StatefulWidget {
  final String category;
  final String institute;
  final String qbName;
  final String description;

  const QbSelectionScreen({
    super.key,
    required this.category,
    required this.institute,
    this.qbName = '',
    this.description = '',
  });

  @override
  State<QbSelectionScreen> createState() => _QbSelectionScreenState();
}

class _QbSelectionScreenState extends State<QbSelectionScreen> {
  String? expandedSubjectId;
  String? selectedSubjectId;
  String? selectedPaperId;
  String? selectedChapterId;

  Subject? currentSubject;
  Paper? currentPaper;
  List<String> viewHistory = [];

  String? tempMode;
  String? tempSubjectId;
  String? tempPaperId;
  String? tempChapterId;
  String tempSelectedSession = 'All';
  String? tempSelectedOption;
  bool tempSessionExpanded = false;

  OverlayEntry? _toastEntry;
  late List<Subject> subjects;
  bool _showAllYears = false;

  bool get isChapterViewOpen =>
      currentSubject != null && currentPaper != null;

  @override
  void initState() {
    super.initState();
    subjects = getSubjectsForCategory(widget.category);
  }

  @override
  void dispose() {
    _toastEntry?.remove();
    super.dispose();
  }

  void showToast(String message) {
    _toastEntry?.remove();
    _toastEntry = OverlayEntry(
      builder: (context) => Positioned(
        bottom: 25,
        left: MediaQuery.of(context).size.width * 0.2,
        right: MediaQuery.of(context).size.width * 0.2,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(30),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 26,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_toastEntry!);
    Future.delayed(const Duration(milliseconds: 1900), () {
      _toastEntry?.remove();
      _toastEntry = null;
    });
  }

  int getTotalChapters(Subject sub) {
    int count = 0;
    for (var p in sub.papers) {
      count += p.chapters.length;
    }
    return count;
  }

  void _openChapterView(Subject sub, Paper paper) {
    setState(() {
      currentSubject = sub;
      currentPaper = paper;
      viewHistory.add('main');
      selectedChapterId = null;
    });
  }

  void _closeChapterView() {
    setState(() {
      currentSubject = null;
      currentPaper = null;
      if (viewHistory.isNotEmpty && viewHistory.last == 'main') {
        viewHistory.removeLast();
      }
    });
  }

  // ✅ FIXED: /books route removed → now goes to /home (book list inline)
  void _handleBackNavigation() {
    if (isChapterViewOpen) {
      _closeChapterView();
    } else {
      context.go('/home');
    }
  }

  Future<void> _navigateToQuestions(
      Map<String, String> filters, String ordering) async {
    if (!mounted) return;
    context.push('/qb-questions', extra: {
      'institute': widget.institute,
      'category': widget.category,
      'description': widget.description,
      'filters': filters,
      'ordering': ordering,
    });
  }

  Future<void> _onYearCardTap(YearItem year) async {
    // Dynamically fetch shifts for this session from DB
    final shifts = await OfflineQBDB.instance
        .getDistinctShifts(widget.institute, year.value);
    if (!mounted) return;

    String? selectedShift;
    if (shifts.isNotEmpty) {
      selectedShift = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => ShiftSelectionSheet(
          institute: widget.institute,
          session: year.value,
          shifts: shifts,
        ),
      );
      if (selectedShift == null || !mounted) return;
    }

    final filters = <String, String>{'session': year.value};
    if (selectedShift != null && selectedShift.isNotEmpty) {
      filters['shift'] = selectedShift;
    }
    _navigateToQuestions(filters, 'subject');
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.qbName.isNotEmpty
        ? widget.qbName
        : '${widget.institute} ${widget.category}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBackNavigation();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(title),
              const Divider(
                  height: 1, thickness: 1, color: Color(0xFFE8ECF1)),
              Expanded(
                child: Container(
                  color: const Color(0xFFF0F4F8),
                  child: isChapterViewOpen
                      ? _buildChapterView()
                      : _buildMainView(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(String title) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: _handleBackNavigation,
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
            child: Text(
              isChapterViewOpen ? (currentPaper?.name ?? title) : title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: Color(0xFF1E293B),
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(width: 38),
        ],
      ),
    );
  }

  Widget _buildMainView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...subjects.map((sub) => _buildSubjectCard(sub)),
          Padding(
            padding:
                const EdgeInsets.only(top: 14, left: 6, right: 6, bottom: 8),
            child: Row(
              children: [
                const FaIcon(FontAwesomeIcons.calendarCheck,
                    size: 14, color: Color(0xFF475569)),
                const SizedBox(width: 8),
                const Text(
                  'Year Wise',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
                const Spacer(),
                Container(height: 1, width: 50, color: const Color(0xFFDDE1E7)),
              ],
            ),
          ),
          if (!_showAllYears && years.length > 3) ...[
            ...years.take(3).map(
                  (year) =>
                      _buildYearCard(year, onTap: () => _onYearCardTap(year)),
                ),
            _buildBlurredSeeMoreCard(years[3]),
          ] else ...[
            ...years.map(
              (year) => _buildYearCard(year, onTap: () => _onYearCardTap(year)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubjectCard(Subject sub) {
    final isExpanded = expandedSubjectId == sub.id;
    final isSelected = selectedSubjectId == sub.id;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isSelected ? const Color(0xFF6366F1) : Colors.transparent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _onSubjectRowTap(sub),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle, color: sub.color),
                    child: Center(
                      child: FaIcon(sub.icon, size: 20, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sub.name,
                            style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B))),
                        Text(
                          '${sub.papers.length}টি Paper · ${getTotalChapters(sub)}টি Chapter',
                          style: const TextStyle(
                              fontSize: 11, color: Color(0xFF94A3B8)),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _onSubjectArrowTap(sub),
                    child: AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: const Color(0xFFE2E8F0), width: 2),
                          color: isExpanded
                              ? const Color(0xFF6366F1)
                              : const Color(0xFFFAFBFC),
                        ),
                        child: Center(
                          child: FaIcon(
                            FontAwesomeIcons.chevronDown,
                            size: 15,
                            color: isExpanded
                                ? Colors.white
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              child: _buildPaperList(sub, isExpanded: isExpanded),
            ),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      ),
    );
  }

  Widget _buildPaperList(Subject sub, {required bool isExpanded}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFC),
        border: Border(
          top: BorderSide(
            color: const Color(0xFFE8ECF1)
                .withValues(alpha: isExpanded ? 1.0 : 0.0),
          ),
        ),
      ),
      child: Column(
        children: sub.papers.map((paper) {
          final isPaperSelected = selectedPaperId == paper.id;
          return InkWell(
            onTap: () => _onPaperRowTap(sub, paper),
            child: Container(
              padding: const EdgeInsets.fromLTRB(28, 13, 16, 13),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isPaperSelected
                          ? const Color(0xFF6366F1)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      paper.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _onPaperArrowTap(sub, paper),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFFE2E8F0), width: 2),
                        color: Colors.white,
                      ),
                      child: const Center(
                        child: FaIcon(FontAwesomeIcons.chevronRight,
                            size: 14, color: Color(0xFF64748B)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildYearCard(YearItem year, {VoidCallback? onTap}) {
    final card = Container(
      margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
              color: const Color(0xFFF8FAFC),
            ),
            child: Center(
              child: Text('${years.indexOf(year) + 1}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: Color(0xFF475569))),
            ),
          ),
          const SizedBox(width: 12),
          Text(year.label,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Color(0xFF334155))),
          const Spacer(),
          const FaIcon(FontAwesomeIcons.chevronRight,
              size: 11, color: Color(0xFFCBD5E1)),
        ],
      ),
    );

    if (onTap == null) return card;
    return InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(14), child: card);
  }

  Widget _buildBlurredSeeMoreCard(YearItem year) {
    return Stack(
      alignment: Alignment.center,
      children: [
        AbsorbPointer(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
            child: Opacity(opacity: 0.65, child: _buildYearCard(year)),
          ),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
            child: Material(
              color: Colors.white.withValues(alpha: 0.6),
              child: InkWell(
                onTap: () => setState(() => _showAllYears = true),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('See More',
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Color(0xFF334155))),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_ios,
                          size: 14, color: Color(0xFF64748B)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChapterView() {
    final paper = currentPaper!;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 18),
      child: Column(
        children: paper.chapters.asMap().entries.map((entry) {
          final index = entry.key;
          final ch = entry.value;
          final isSelected = selectedChapterId == ch.id;

          return InkWell(
            onTap: () => _onChapterRowTap(ch),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFFAFAFF) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF6366F1)
                      : const Color(0xFFE2E8F0),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 3,
                      offset: const Offset(0, 1)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                          color: const Color(0xFFE2E8F0), width: 2),
                      color: const Color(0xFFF8FAFC),
                    ),
                    child: Center(
                      child: Text('${index + 1}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: Color(0xFF475569))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(ch.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: Color(0xFF334155))),
                  ),
                  GestureDetector(
                    onTap: () => _onChapterArrowTap(ch),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFFE2E8F0), width: 2),
                        color: Colors.white,
                      ),
                      child: const Center(
                        child: FaIcon(FontAwesomeIcons.chevronRight,
                            size: 14, color: Color(0xFF64748B)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _onSubjectRowTap(Subject sub) {
    setState(() {
      selectedSubjectId = sub.id;
      selectedPaperId = null;
      selectedChapterId = null;
    });
    _openSelectionPopup('subject', sub.id, null, null);
  }

  void _onSubjectArrowTap(Subject sub) {
    setState(() {
      expandedSubjectId = expandedSubjectId == sub.id ? null : sub.id;
      if (expandedSubjectId == sub.id) selectedSubjectId = sub.id;
    });
  }

  void _onPaperRowTap(Subject sub, Paper paper) {
    setState(() {
      selectedSubjectId = sub.id;
      selectedPaperId = paper.id;
      selectedChapterId = null;
    });
    _openSelectionPopup('paper', sub.id, paper.id, null);
  }

  void _onPaperArrowTap(Subject sub, Paper paper) {
    setState(() {
      selectedSubjectId = sub.id;
      selectedPaperId = paper.id;
      selectedChapterId = null;
    });
    _openChapterView(sub, paper);
  }

  void _onChapterRowTap(Chapter ch) {
    setState(() => selectedChapterId = ch.id);
    _openSelectionPopup(
        'chapter', currentSubject!.id, currentPaper!.id, ch.id);
  }

  void _onChapterArrowTap(Chapter ch) {
    _openTopicBottomSheet(ch);
  }

  void _openSelectionPopup(
      String mode, String? subjectId, String? paperId, String? chapterId) {
    tempMode = mode;
    tempSubjectId = subjectId;
    tempPaperId = paperId;
    tempChapterId = chapterId;
    tempSelectedSession = 'All';
    tempSelectedOption = null;
    tempSessionExpanded = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SelectionSheet(parentState: this),
    );
  }

  void _openTopicBottomSheet(Chapter chapter) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TopicSheet(
        chapter: chapter,
        onTopicSelected: (topic) {
          final filters = <String, String>{
            'subject': currentSubject!.id,
            'paper': currentPaper!.id,
            'chapter': chapter.name,
            'topic': topic,
          };
          _navigateToQuestions(filters, 'topic');
        },
      ),
    );
  }

  void _confirmSubjectSelection() {
    final filters = <String, String>{'subject': tempSubjectId!};
    if (tempSelectedSession != 'All') {
      filters['session'] = tempSelectedSession;
    }
    _navigateToQuestions(filters, '');
  }

  void _confirmPaperSelection() {
    final filters = <String, String>{
      'subject': tempSubjectId!,
      'paper': tempPaperId!,
    };
    if (tempSelectedSession != 'All') {
      filters['session'] = tempSelectedSession;
    }
    String ordering = '';
    if (tempSelectedOption == 'Sequence') {
      ordering = 'chapter';
    }
    _navigateToQuestions(filters, ordering);
  }

  void _confirmChapterSelection() {
    final chapter =
        currentPaper?.chapters.firstWhere((c) => c.id == tempChapterId);
    final filters = <String, String>{
      'subject': tempSubjectId!,
      'paper': tempPaperId!,
      'chapter': chapter?.name ?? tempChapterId!,
    };
    String ordering = '';
    if (tempSelectedOption == 'Sequence') {
      ordering = 'topic';
    }
    _navigateToQuestions(filters, ordering);
  }
}

// ---------- Topic Sheet ----------
class _TopicSheet extends StatelessWidget {
  final Chapter chapter;
  final ValueChanged<String>? onTopicSelected;

  const _TopicSheet({required this.chapter, this.onTopicSelected});

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom + 16;
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.68),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD1D5DB),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text('📌 ${chapter.name}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Color(0xFF1E293B))),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFFF1F5F9)),
                    child: const Center(
                      child: FaIcon(FontAwesomeIcons.xmark,
                          size: 12, color: Color(0xFF64748B)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          Flexible(
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
              itemCount: chapter.topics.length,
              itemBuilder: (context, index) {
                final topic = chapter.topics[index];
                return InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    onTopicSelected?.call(topic);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 5),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                            radius: 3.5, backgroundColor: Color(0xFFCBD5E1)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: MathTextWidget(
                            rawText: '${index + 1}. $topic',
                            textStyle: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Selection Sheet ----------
class _SelectionSheet extends StatefulWidget {
  final _QbSelectionScreenState parentState;
  const _SelectionSheet({required this.parentState});

  @override
  State<_SelectionSheet> createState() => _SelectionSheetState();
}

class _SelectionSheetState extends State<_SelectionSheet> {
  late String mode;
  late String? subjectId;
  late String? paperId;
  late String? chapterId;
  late String selectedSession;
  late String? selectedOption;
  late bool sessionExpanded;

  @override
  void initState() {
    super.initState();
    final p = widget.parentState;
    mode = p.tempMode!;
    subjectId = p.tempSubjectId;
    paperId = p.tempPaperId;
    chapterId = p.tempChapterId;
    selectedSession = p.tempSelectedSession;
    selectedOption = p.tempSelectedOption;
    sessionExpanded = p.tempSessionExpanded;
  }

  void _updateParent() {
    final p = widget.parentState;
    p.tempSelectedSession = selectedSession;
    p.tempSelectedOption = selectedOption;
    p.tempSessionExpanded = sessionExpanded;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom + 16;
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.70),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD1D5DB),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Row(
              children: [
                if (mode == 'subject')
                  const FaIcon(FontAwesomeIcons.calendarDays,
                      size: 16, color: Color(0xFF6366F1))
                else if (mode == 'paper')
                  const FaIcon(FontAwesomeIcons.sliders,
                      size: 16, color: Color(0xFF6366F1))
                else
                  const FaIcon(FontAwesomeIcons.bookOpen,
                      size: 16, color: Color(0xFF6366F1)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    mode == 'subject' ? 'সেশন বাছাই করুন' : 'অপশন বাছাই করুন',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Color(0xFF1E293B)),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFFF1F5F9)),
                    child: const Center(
                      child: FaIcon(FontAwesomeIcons.xmark,
                          size: 12, color: Color(0xFF64748B)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _buildScrollableContent(),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
            child: _buildFooterButtons(),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildScrollableContent() {
    if (mode == 'subject') {
      return sessionList
          .map((session) => _buildOptionCard(
                session,
                selected: selectedSession == session,
                onTap: () {
                  setState(() {
                    selectedSession = session;
                    _updateParent();
                  });
                },
                trailing: selectedSession == session
                    ? const FaIcon(FontAwesomeIcons.circleCheck,
                        size: 16, color: Color(0xFF6366F1))
                    : null,
              ))
          .toList();
    } else if (mode == 'paper') {
      return [
        _buildOptionCard('এলোমেলো',
            selected: selectedOption == 'Random',
            onTap: () {
              setState(() {
                selectedOption = 'Random';
                _updateParent();
              });
            },
            trailing: selectedOption == 'Random'
                ? const FaIcon(FontAwesomeIcons.circleCheck,
                    size: 16, color: Color(0xFF6366F1))
                : null),
        _buildOptionCard('অধ্যায় ভিত্তিক',
            selected: selectedOption == 'Sequence',
            onTap: () {
              setState(() {
                selectedOption = 'Sequence';
                _updateParent();
              });
            },
            trailing: selectedOption == 'Sequence'
                ? const FaIcon(FontAwesomeIcons.circleCheck,
                    size: 16, color: Color(0xFF6366F1))
                : null),
        const SizedBox(height: 6),
        InkWell(
          onTap: () {
            setState(() {
              sessionExpanded = !sessionExpanded;
              _updateParent();
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const FaIcon(FontAwesomeIcons.calendarCheck,
                    size: 14, color: Color(0xFF64748B)),
                const SizedBox(width: 8),
                const Text('Session: ',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text(selectedSession,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155))),
                const Spacer(),
                FaIcon(
                  sessionExpanded
                      ? FontAwesomeIcons.chevronUp
                      : FontAwesomeIcons.chevronDown,
                  size: 12,
                  color: const Color(0xFF64748B),
                ),
              ],
            ),
          ),
        ),
        if (sessionExpanded)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Column(
              children: sessionList.map((session) {
                return InkWell(
                  onTap: () {
                    setState(() {
                      selectedSession = session;
                      _updateParent();
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    margin: const EdgeInsets.only(top: 5),
                    decoration: BoxDecoration(
                      color: selectedSession == session
                          ? const Color(0xFFEEF2FF)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selectedSession == session
                            ? const Color(0xFF6366F1)
                            : Colors.transparent,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(session,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: selectedSession == session
                                    ? const Color(0xFF4338CA)
                                    : const Color(0xFF334155),
                              )),
                        ),
                        if (selectedSession == session)
                          const FaIcon(FontAwesomeIcons.check,
                              size: 12, color: Color(0xFF6366F1)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ];
    } else {
      return [
        _buildOptionCard('এলোমেলো',
            selected: selectedOption == 'Random',
            onTap: () {
              setState(() {
                selectedOption = 'Random';
                _updateParent();
              });
            },
            trailing: selectedOption == 'Random'
                ? const FaIcon(FontAwesomeIcons.circleCheck,
                    size: 16, color: Color(0xFF6366F1))
                : null),
        _buildOptionCard('টপিক ভিত্তিক',
            selected: selectedOption == 'Sequence',
            onTap: () {
              setState(() {
                selectedOption = 'Sequence';
                _updateParent();
              });
            },
            trailing: selectedOption == 'Sequence'
                ? const FaIcon(FontAwesomeIcons.circleCheck,
                    size: 16, color: Color(0xFF6366F1))
                : null),
      ];
    }
  }

  Widget _buildFooterButtons() {
    final confirmEnabled = mode == 'subject' || selectedOption != null;

    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: const Text('Cancel',
                style: TextStyle(color: Color(0xFF334155))),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton(
            onPressed: confirmEnabled
                ? () {
                    Navigator.pop(context);
                    if (mode == 'subject') {
                      widget.parentState._confirmSubjectSelection();
                    } else if (mode == 'paper') {
                      widget.parentState._confirmPaperSelection();
                    } else {
                      widget.parentState._confirmChapterSelection();
                    }
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30)),
              padding: const EdgeInsets.symmetric(vertical: 12),
              disabledBackgroundColor: const Color(0xFFCBD5E1),
              disabledForegroundColor: const Color(0xFF94A3B8),
            ),
            child: const Text('Confirm'),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionCard(String title,
      {bool selected = false, VoidCallback? onTap, Widget? trailing}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEEF2FF) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color:
                selected ? const Color(0xFF6366F1) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Text(title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: selected
                      ? const Color(0xFF4338CA)
                      : const Color(0xFF334155),
                )),
            const Spacer(),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }
}

// ---------- Shift Sheet ----------
class ShiftSelectionSheet extends StatelessWidget {
  final String institute;
  final String session;
  final List<String> shifts;

  const ShiftSelectionSheet({
    super.key,
    required this.institute,
    required this.session,
    required this.shifts,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom + 16;
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD1D5DB),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Row(
              children: [
                const FaIcon(FontAwesomeIcons.layerGroup,
                    size: 16, color: Color(0xFF6366F1)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Shift বাছাই করুন',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: Color(0xFF1E293B))),
                      const SizedBox(height: 2),
                      Text('$institute · $session',
                          style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFFF1F5F9)),
                    child: const Center(
                      child: FaIcon(FontAwesomeIcons.xmark,
                          size: 12, color: Color(0xFF64748B)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          Flexible(
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
              itemCount: shifts.length,
              itemBuilder: (context, index) {
                final code = shifts[index];
                return InkWell(
                  onTap: () => Navigator.pop(context, code),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                                color: const Color(0xFFE2E8F0), width: 2),
                            color: const Color(0xFFF8FAFC),
                          ),
                          child: Center(
                            child: Text('${index + 1}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: Color(0xFF475569))),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Shift $code',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: Color(0xFF334155))),
                        ),
                        const FaIcon(FontAwesomeIcons.chevronRight,
                            size: 11, color: Color(0xFFCBD5E1)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}