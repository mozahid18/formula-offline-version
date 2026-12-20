import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStreakData {
  final int streakCount;
  final int longestStreak;
  final DateTime? lastActiveDate;
  final List<DateTime> activeDates;

  const LocalStreakData({
    required this.streakCount,
    required this.longestStreak,
    this.lastActiveDate,
    required this.activeDates,
  });

  factory LocalStreakData.empty() => const LocalStreakData(
        streakCount: 0,
        longestStreak: 0,
        lastActiveDate: null,
        activeDates: [],
      );

  bool get isStreakToday {
    if (lastActiveDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = DateTime(
        lastActiveDate!.year, lastActiveDate!.month, lastActiveDate!.day);
    return last == today;
  }

  List<Map<String, dynamic>> buildWeekDays() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday % 7));

    const dayNames = ['রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি'];
    final activeSet =
        activeDates.map((d) => DateTime(d.year, d.month, d.day)).toSet();

    return List.generate(7, (i) {
      final date = weekStart.add(Duration(days: i));
      return {
        'day_name': dayNames[i],
        'achieved': activeSet.contains(date),
        'is_today': date == today,
        'is_future': date.isAfter(today),
      };
    });
  }

  Map<String, dynamic> toJson() => {
        'streak_count': streakCount,
        'longest_streak': longestStreak,
        'last_active_date': lastActiveDate?.toIso8601String(),
        'active_dates': activeDates.map((d) => d.toIso8601String()).toList(),
      };

  factory LocalStreakData.fromJson(Map<String, dynamic> json) {
    return LocalStreakData(
      streakCount: (json['streak_count'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      lastActiveDate: json['last_active_date'] != null
          ? DateTime.tryParse(json['last_active_date'])
          : null,
      activeDates: (json['active_dates'] as List? ?? [])
          .map((e) => DateTime.tryParse(e.toString()))
          .whereType<DateTime>()
          .toList(),
    );
  }
}

class LocalStreakService {
  static const _key = 'local_streak_v1';

  static Future<LocalStreakData> getData() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return LocalStreakData.empty();
    try {
      return LocalStreakData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return LocalStreakData.empty();
    }
  }

  /// Call when user completes an exam / answers a set of questions.
  static Future<LocalStreakData> recordActivity() async {
    final prefs = await SharedPreferences.getInstance();
    final data = await getData();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (data.isStreakToday) return data;

    int newStreak;
    if (data.lastActiveDate == null) {
      newStreak = 1;
    } else {
      final last = DateTime(data.lastActiveDate!.year,
          data.lastActiveDate!.month, data.lastActiveDate!.day);
      newStreak = today.difference(last).inDays == 1
          ? data.streakCount + 1
          : 1;
    }

    final newLongest =
        newStreak > data.longestStreak ? newStreak : data.longestStreak;

    final newDates = [...data.activeDates, today];
    if (newDates.length > 30) {
      newDates.removeRange(0, newDates.length - 30);
    }

    final updated = LocalStreakData(
      streakCount: newStreak,
      longestStreak: newLongest,
      lastActiveDate: today,
      activeDates: newDates,
    );
    await prefs.setString(_key, jsonEncode(updated.toJson()));
    return updated;
  }
}