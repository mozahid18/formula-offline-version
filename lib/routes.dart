import 'package:go_router/go_router.dart';

import 'features/intro/intro_screen.dart';
import 'features/home/home_screen.dart';
import 'features/home/weekly_streak_screen.dart';
import 'features/question_bank/books_screen.dart';
import 'features/question_bank/qb_selection_screen.dart';
import 'features/question_bank/qb_questions_screen.dart';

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
    GoRoute(path: '/intro', builder: (_, __) => const IntroScreen()),
    GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
    GoRoute(
        path: '/weekly-streak',
        builder: (_, __) => const WeeklyStreakScreen()),
    GoRoute(path: '/books', builder: (_, __) => const BooksScreen()),
    GoRoute(
      path: '/books/:category/:institute/qb-selection',
      builder: (context, state) {
        final category = state.pathParameters['category']!;
        final institute = state.pathParameters['institute']!;
        String qbName = '';
        String description = '';
        final extra = state.extra;
        if (extra is Map) {
          qbName = extra['qbName'] ?? '';
          description = extra['description'] ?? '';
        }
        return QbSelectionScreen(
          category: category,
          institute: institute,
          qbName: qbName,
          description: description,
        );
      },
    ),
    GoRoute(
      path: '/qb-questions',
      builder: (_, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return QbQuestionsScreen(extra: extra);
      },
    ),
  ],
);