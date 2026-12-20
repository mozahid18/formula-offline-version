import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'features/intro/intro_screen.dart';
import 'features/home/home_screen.dart';
import 'features/home/weekly_streak_screen.dart';
import 'features/question_bank/qb_selection_screen.dart';
import 'features/question_bank/qb_questions_screen.dart';
import 'features/exam/exam_models.dart';
import 'features/exam/exam_selection_screen.dart';
import 'features/exam/exam_face_screen.dart';
import 'features/exam/exam_result_screen.dart';

/// Set by main.dart before runApp().
bool introSeenCache = false;

final appRouter = GoRouter(
  initialLocation: '/home',
  redirect: (context, state) {
    final loc = state.matchedLocation;
    final isIntro = loc == '/intro';

    if (!introSeenCache && !isIntro) return '/intro';
    if (introSeenCache && isIntro) return '/home';
    return null;
  },
  routes: [
    // ── Intro ──
    GoRoute(
      path: '/intro',
      builder: (_, __) => const IntroScreen(),
    ),

    // ── Home (books list is now inline) ──
    GoRoute(
      path: '/home',
      builder: (_, __) => const HomeScreen(),
    ),

    // ── Weekly Streak ──
    GoRoute(
      path: '/weekly-streak',
      builder: (_, __) => const WeeklyStreakScreen(),
    ),

    // ── Backward-compat redirect: /books → /home ──
    // Book list moved inline into HomeScreen. This redirect keeps
    // any legacy `context.go('/books')` calls working.
    GoRoute(
      path: '/books',
      redirect: (_, __) => '/home',
    ),

    // ── Question Bank Selection ──
    GoRoute(
      path: '/books/:category/:institute/qb-selection',
      builder: (context, state) {
        final category = state.pathParameters['category']!;
        final institute = state.pathParameters['institute']!;
        String qbName = '';
        String description = '';
        final extra = state.extra;
        if (extra is Map) {
          qbName = (extra['qbName'] as String?) ?? '';
          description = (extra['description'] as String?) ?? '';
        }
        return QbSelectionScreen(
          category: category,
          institute: institute,
          qbName: qbName,
          description: description,
        );
      },
    ),

    // ── Question Bank — Questions viewer ──
    GoRoute(
      path: '/qb-questions',
      builder: (_, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return QbQuestionsScreen(extra: extra);
      },
    ),

    // ── Exam — Selection ──
    GoRoute(
      path: '/exam/selection',
      builder: (_, __) => const ExamSelectionScreen(),
    ),

    // ── Exam — Face (running exam) ──
    GoRoute(
      path: '/exam/face',
      builder: (_, state) {
        final extra = state.extra as Map<String, dynamic>?;
        if (extra == null || extra['session'] is! ExamSession) {
          return const _RouteErrorScreen(
            message: 'পরীক্ষা সেশন পাওয়া যায়নি',
          );
        }
        return ExamFaceScreen(session: extra['session'] as ExamSession);
      },
    ),

    // ── Exam — Result ──
    GoRoute(
      path: '/exam/result',
      builder: (_, state) {
        final extra = state.extra as Map<String, dynamic>?;
        if (extra == null || extra['result'] is! ExamResult) {
          return const _RouteErrorScreen(
            message: 'ফলাফল পাওয়া যায়নি',
          );
        }
        return ExamResultScreen(result: extra['result'] as ExamResult);
      },
    ),
  ],
);

// ============================================================
// Error fallback screen for malformed navigation
// ============================================================
class _RouteErrorScreen extends StatelessWidget {
  final String message;

  const _RouteErrorScreen({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ত্রুটি'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 56,
                color: Color(0xFFEF4444),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go('/home'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'হোমে যাও',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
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