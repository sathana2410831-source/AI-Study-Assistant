import 'package:supabase_flutter/supabase_flutter.dart';

class StreakService {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // CURRENT USER
  // ============================================================

  String? get _userId {
    return _supabase.auth.currentUser?.id;
  }

  // ============================================================
  // RECORD TODAY'S STUDY
  // ============================================================

  Future<void> recordStudyToday() async {
    final userId = _userId;

    if (userId == null) {
      throw Exception(
        'User is not logged in.',
      );
    }

    final today = _dateOnly(
      DateTime.now(),
    );

    await _supabase
        .from('study_streaks')
        .upsert(
      {
        'user_id': userId,
        'study_date': _databaseDate(today),
      },
      onConflict: 'user_id,study_date',
    );
  }

  // ============================================================
  // CURRENT STREAK
  // ============================================================

  Future<int> getCurrentStreak() async {
    final userId = _userId;

    if (userId == null) {
      return 0;
    }

    final data = await _supabase
        .from('study_streaks')
        .select('study_date')
        .eq('user_id', userId)
        .order(
      'study_date',
      ascending: false,
    );

    if (data.isEmpty) {
      return 0;
    }

    final dates = data
        .map<DateTime?>(
          (item) => _parseDate(
        item['study_date'],
      ),
    )
        .whereType<DateTime>()
        .map(_dateOnly)
        .toList();

    if (dates.isEmpty) {
      return 0;
    }

    // Remove duplicate dates.
    final uniqueDates = <DateTime>{};

    for (final date in dates) {
      uniqueDates.add(date);
    }

    final sortedDates = uniqueDates.toList()
      ..sort(
            (a, b) => b.compareTo(a),
      );

    final today = _dateOnly(
      DateTime.now(),
    );

    final yesterday = today.subtract(
      const Duration(days: 1),
    );

    // If the latest study was before yesterday,
    // the current streak is zero.
    if (sortedDates.first != today &&
        sortedDates.first != yesterday) {
      return 0;
    }

    int streak = 0;

    DateTime expectedDate =
        sortedDates.first;

    for (final date in sortedDates) {
      if (date == expectedDate) {
        streak++;

        expectedDate = expectedDate.subtract(
          const Duration(days: 1),
        );
      } else if (date.isBefore(expectedDate)) {
        break;
      }
    }

    return streak;
  }

  // ============================================================
  // LONGEST STREAK
  // ============================================================

  Future<int> getLongestStreak() async {
    final userId = _userId;

    if (userId == null) {
      return 0;
    }

    final data = await _supabase
        .from('study_streaks')
        .select('study_date')
        .eq('user_id', userId)
        .order(
      'study_date',
      ascending: true,
    );

    if (data.isEmpty) {
      return 0;
    }

    final uniqueDates = <DateTime>{};

    for (final item in data) {
      final parsed = _parseDate(
        item['study_date'],
      );

      if (parsed != null) {
        uniqueDates.add(
          _dateOnly(parsed),
        );
      }
    }

    if (uniqueDates.isEmpty) {
      return 0;
    }

    final dates = uniqueDates.toList()
      ..sort(
            (a, b) => a.compareTo(b),
      );

    int longest = 1;
    int current = 1;

    for (int i = 1; i < dates.length; i++) {
      final difference = dates[i]
          .difference(dates[i - 1])
          .inDays;

      if (difference == 1) {
        current++;

        if (current > longest) {
          longest = current;
        }
      } else {
        current = 1;
      }
    }

    return longest;
  }

  // ============================================================
  // STREAK INFORMATION
  // ============================================================

  Future<Map<String, dynamic>> getStreakInfo() async {
    final current =
    await getCurrentStreak();

    final longest =
    await getLongestStreak();

    return {
      'currentStreak': current,
      'longestStreak': longest,
      'badges': _getBadges(current),
    };
  }

  // ============================================================
  // BADGES
  // ============================================================

  List<String> _getBadges(int streak) {
    final badges = <String>[];

    if (streak >= 7) {
      badges.add(
        '🏅 7-Day Learner',
      );
    }

    if (streak >= 30) {
      badges.add(
        '🥈 30-Day Learner',
      );
    }

    if (streak >= 100) {
      badges.add(
        '🥇 100-Day Learner',
      );
    }

    return badges;
  }

  // ============================================================
  // DATE ONLY
  // ============================================================

  DateTime _dateOnly(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day,
    );
  }

  // ============================================================
  // PARSE DATABASE DATE
  // ============================================================

  DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }

    try {
      return DateTime.parse(
        value.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // DATABASE DATE FORMAT
  // ============================================================

  String _databaseDate(DateTime date) {
    final month = date.month
        .toString()
        .padLeft(2, '0');

    final day = date.day
        .toString()
        .padLeft(2, '0');

    return '${date.year}-$month-$day';
  }
}