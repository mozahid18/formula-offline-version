import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import '../../core/streak_service.dart';

class WeeklyStreakScreen extends StatefulWidget {
  const WeeklyStreakScreen({super.key});

  @override
  State<WeeklyStreakScreen> createState() => _WeeklyStreakScreenState();
}

class _WeeklyStreakScreenState extends State<WeeklyStreakScreen> {
  LocalStreakData? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await LocalStreakService.getData();
    if (!mounted) return;
    setState(() {
      _data = d;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    const bgGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFF5F7FA), Color(0xFFE4EBF5)],
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/home');
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
            onPressed: () => context.go('/home'),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: Container(
          decoration: const BoxDecoration(gradient: bgGradient),
          child: SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: _buildBody(),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final d = _data ?? LocalStreakData.empty();
    final weekDays = d.buildWeekDays();

    return Container(
      constraints: const BoxConstraints(maxWidth: 500),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          SizedBox(
            width: 90,
            height: 90,
            child: Lottie.asset(
              'assets/lottie/streak_flame.json',
              repeat: true,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.local_fire_department,
                size: 60,
                color: Color(0xFFF97316),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'আপনার সাপ্তাহিক স্ট্রিক',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${d.streakCount}',
            style: const TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w800,
              color: Color(0xFFF97316),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'সর্বোচ্চ স্ট্রিক: ${d.longestStreak} দিন',
            style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: weekDays.map(_buildDayCircle).toList(),
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              // ✅ FIXED: /books route removed → now goes to /home
              onPressed: () => context.go('/home'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(40)),
              ),
              child: const Text(
                'প্রশ্নব্যাংকে যাও',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayCircle(Map<String, dynamic> day) {
    final dayName = day['day_name'] as String;
    final isAchieved = day['achieved'] as bool;
    final isToday = day['is_today'] as bool;
    final isFuture = day['is_future'] as bool;

    Color bgColor;
    Color textColor;
    BoxBorder? border;

    if (isAchieved) {
      bgColor = const Color(0xFFF97316);
      textColor = Colors.white;
    } else if (isToday) {
      bgColor = const Color(0xFFFFF3E6);
      textColor = const Color(0xFFC2410C);
      border = Border.all(color: const Color(0xFFF97316), width: 3);
    } else if (isFuture) {
      bgColor = Colors.transparent;
      textColor = const Color(0xFFA0AEC0);
      border = Border.all(color: const Color(0xFFA0AEC0), width: 2);
    } else {
      bgColor = const Color(0xFFE2E8F0);
      textColor = const Color(0xFF64748B);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: border,
      ),
      child: Center(
        child: Text(
          dayName,
          style: TextStyle(
              color: textColor, fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
    );
  }
}