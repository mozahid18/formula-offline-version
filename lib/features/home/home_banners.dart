import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';

import 'home_screen.dart' show localStreakProvider;

class BannerStrip extends ConsumerStatefulWidget {
  final double screenWidth;
  const BannerStrip({super.key, required this.screenWidth});

  @override
  ConsumerState<BannerStrip> createState() => _BannerStripState();
}

class _BannerStripState extends ConsumerState<BannerStrip> {
  late final PageController _controller;
  Timer? _timer;
  static const int _initialPage = 10000;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: _initialPage);
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted && _controller.hasClients) {
        _controller.nextPage(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final streakAsync = ref.watch(localStreakProvider);
    final streakCount = streakAsync.when(
      data: (d) => d.streakCount,
      loading: () => 0,
      error: (_, __) => 0,
    );
    final isActive = streakAsync.when(
      data: (d) => d.isStreakToday,
      loading: () => false,
      error: (_, __) => false,
    );

    return SizedBox(
      height: widget.screenWidth > 400 ? 115 : 110,
      child: PageView.builder(
        controller: _controller,
        itemBuilder: (context, index) {
          if (index % 2 == 0) {
            return _StreakBanner(streakCount: streakCount, isActive: isActive);
          }
          return const _ExamBanner();
        },
      ),
    );
  }
}

class _StreakBanner extends StatelessWidget {
  final int streakCount;
  final bool isActive;
  const _StreakBanner({required this.streakCount, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final title = streakCount == 0
        ? 'আজ স্ট্রিক শুরু করো!'
        : '$streakCount দিনের স্ট্রিক!';
    final subtitle = streakCount == 0
        ? 'প্রতিদিন পরীক্ষা দাও'
        : isActive
            ? 'আজকের স্ট্রিক সম্পন্ন ✓'
            : 'পরীক্ষা দিয়ে স্ট্রিক বাড়াও';

    return GestureDetector(
      onTap: () => context.push('/weekly-streak'),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF97316), Color(0xFFEA580C)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: Icon(
                  Icons.local_fire_department_rounded,
                  size: 30,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded,
                color: Colors.white, size: 22),
          ],
        ),
      ),
    );
  }
}

class _ExamBanner extends StatelessWidget {
  const _ExamBanner();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/exam/selection'),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: FaIcon(
                  FontAwesomeIcons.clipboardCheck,
                  size: 26,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'নিজেকে যাচাই করো!',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'কাস্টম পরীক্ষায় দক্ষতা বাড়াও',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_rounded,
                color: Colors.white, size: 22),
          ],
        ),
      ),
    );
  }
}