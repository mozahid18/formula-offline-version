import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../../core/streak_service.dart';
import '../question_bank/database.dart';
import '../question_bank/selection_data.dart';
import 'home_banners.dart';

final localStreakProvider = FutureProvider<LocalStreakData>((ref) async {
  return LocalStreakService.getData();
});

final bookListProvider = FutureProvider<List<OfflineBook>>((ref) async {
  return _buildBooksList();
});

Future<List<OfflineBook>> _buildBooksList() async {
  final institutes = await OfflineQBDB.instance.getDistinctInstitutes();
  final metadata = await QbSeeder.getBooksMetadata();

  final books = <OfflineBook>[];
  int autoId = 1;

  for (final institute in institutes) {
    final meta = metadata[institute];
    final questionCount =
        await OfflineQBDB.instance.getQuestionCount(institute);

    final rawCategory = meta?['category'] as String?;
    final category =
        (rawCategory == null || rawCategory.isEmpty) ? 'all' : rawCategory;

    final defaultName = '$institute প্রশ্নব্যাংক';
    final defaultDesc = '$institute এর $questionCount টি প্রশ্ন';

    books.add(OfflineBook(
      id: (meta?['id'] as num?)?.toInt() ?? autoId,
      category: category,
      instituteName: institute,
      qbName: (meta?['qb_name'] as String?) ?? defaultName,
      description: (meta?['description'] as String?) ?? defaultDesc,
      imageUrl: (meta?['image_url'] as String?) ?? '',
      priority: (meta?['priority'] as num?)?.toInt() ?? 0,
    ));
    autoId++;
  }

  books.sort((a, b) {
    if (a.priority == 0 && b.priority == 0) {
      return a.instituteName.compareTo(b.instituteName);
    }
    if (a.priority == 0) return 1;
    if (b.priority == 0) return -1;
    return a.priority.compareTo(b.priority);
  });

  return books;
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streakAsync = ref.watch(localStreakProvider);
    final booksAsync = ref.watch(bookListProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(localStreakProvider);
            ref.invalidate(bookListProvider);
            await Future.wait([
              ref.read(localStreakProvider.future),
              ref.read(bookListProvider.future),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── TOP BAR ──
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Formula',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    streakAsync.when(
                      data: (d) => _StreakIconButton(
                        count: d.streakCount,
                        active: d.isStreakToday,
                      ),
                      loading: () =>
                          const _StreakIconButton(count: 0, active: false),
                      error: (_, __) =>
                          const _StreakIconButton(count: 0, active: false),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ── BANNER ──
                BannerStrip(screenWidth: MediaQuery.of(context).size.width),
                const SizedBox(height: 24),

                // ── OFFLINE EXAM CARD ──
                _OfflineExamCard(
                  onTap: () => context.push('/exam/selection'),
                ),
                const SizedBox(height: 28),

                // ── QUESTION BANK SECTION ──
                const Text(
                  'প্রশ্নব্যাংক',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'সব প্রশ্ন এখন অফলাইনে',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 14),

                // ── BOOK LIST ──
                booksAsync.when(
                  data: (books) {
                    if (books.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.folder_off_rounded,
                                size: 40, color: Color(0xFF94A3B8)),
                            SizedBox(height: 10),
                            Text(
                              'কোনো প্রশ্নব্যাংক পাওয়া যায়নি',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B)),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'assets/questionbank/ এ\n*.json.gz ফাইল রাখুন',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: books
                          .map((b) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _BookCard(
                                  book: b,
                                  onTap: () => context.go(
                                    '/books/${b.category}/${b.instituteName}/qb-selection',
                                    extra: {
                                      'qbName': b.qbName,
                                      'description': b.description,
                                    },
                                  ),
                                ),
                              ))
                          .toList(),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                        child: Text('Error: $e',
                            style: const TextStyle(color: Colors.red))),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Streak pill ───
class _StreakIconButton extends StatelessWidget {
  final int count;
  final bool active;
  const _StreakIconButton({required this.count, required this.active});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/weekly-streak'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [Color(0xFFFF6B6B), Color(0xFFEE5A24)],
                )
              : null,
          color: active ? null : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1A000000), blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              size: 20,
              color: active ? Colors.white : Colors.grey.shade700,
            ),
            const SizedBox(width: 5),
            Text(
              '$count',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: active ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Offline Exam Card ───
class _OfflineExamCard extends StatelessWidget {
  final VoidCallback onTap;
  const _OfflineExamCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Center(
                child: FaIcon(FontAwesomeIcons.clipboardCheck,
                    size: 26, color: Colors.white),
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'অফলাইন পরীক্ষা',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'ইন্টারনেট ছাড়া পরীক্ষা দাও',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded,
                color: Colors.white, size: 24),
          ],
        ),
      ),
    );
  }
}

// ─── Book Card (new design — no image) ───
class _BookCard extends StatelessWidget {
  final OfflineBook book;
  final VoidCallback onTap;
  const _BookCard({required this.book, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Deterministic color from institute name
    const palette = [
      Color(0xFF6366F1),
      Color(0xFF10B981),
      Color(0xFFF59E0B),
      Color(0xFFEC4899),
      Color(0xFF06B6D4),
      Color(0xFF8B5CF6),
    ];
    final colorIdx =
        book.instituteName.codeUnits.fold<int>(0, (a, b) => a + b) %
            palette.length;
    final accent = palette[colorIdx];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x0F000000)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                book.instituteName.isNotEmpty
                    ? book.instituteName[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.qbName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    book.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(Icons.arrow_forward_rounded,
                    size: 16, color: accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}