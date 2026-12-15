import 'package:flutter/material.dart';

import '../services/streak_service.dart';

class StreakScreen extends StatefulWidget {
  const StreakScreen({super.key});

  @override
  State<StreakScreen> createState() =>
      _StreakScreenState();
}

class _StreakScreenState
    extends State<StreakScreen> {
  final StreakService _streakService =
  StreakService();

  bool _isLoading = true;

  int _currentStreak = 0;

  int _longestStreak = 0;

  List<String> _badges = [];

  @override
  void initState() {
    super.initState();

    _loadStreak();
  }

  Future<void> _loadStreak() async {
    try {
      final data =
      await _streakService
          .getStreakInfo();

      if (!mounted) return;

      setState(() {
        _currentStreak =
        data['currentStreak'] as int;

        _longestStreak =
        data['longestStreak'] as int;

        _badges =
        List<String>.from(
          data['badges'] ?? [],
        );

        _isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'Streak error: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(
      BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Study Streak',
        ),
      ),

      body: _isLoading
          ? const Center(
        child:
        CircularProgressIndicator(),
      )
          : RefreshIndicator(
        onRefresh:
        _loadStreak,
        child: ListView(
          padding:
          const EdgeInsets.all(
            20,
          ),
          children: [
            const SizedBox(
              height: 20,
            ),

            // ==========================================
            // FIRE ICON
            // ==========================================

            const Icon(
              Icons
                  .local_fire_department,
              size: 90,
            ),

            const SizedBox(
              height: 15,
            ),

            const Text(
              'Keep Learning!',
              textAlign:
              TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 30,
            ),

            // ==========================================
            // CURRENT STREAK
            // ==========================================

            Card(
              child: Padding(
                padding:
                const EdgeInsets.all(
                  24,
                ),
                child: Column(
                  children: [
                    const Text(
                      'Current Streak',
                      style:
                      TextStyle(
                        fontSize: 18,
                        fontWeight:
                        FontWeight
                            .bold,
                      ),
                    ),

                    const SizedBox(
                      height: 10,
                    ),

                    Text(
                      '$_currentStreak Days',
                      style:
                      const TextStyle(
                        fontSize: 38,
                        fontWeight:
                        FontWeight
                            .bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(
              height: 16,
            ),

            // ==========================================
            // LONGEST STREAK
            // ==========================================

            Card(
              child: Padding(
                padding:
                const EdgeInsets.all(
                  24,
                ),
                child: Column(
                  children: [
                    const Text(
                      'Longest Streak',
                      style:
                      TextStyle(
                        fontSize: 18,
                        fontWeight:
                        FontWeight
                            .bold,
                      ),
                    ),

                    const SizedBox(
                      height: 10,
                    ),

                    Text(
                      '$_longestStreak Days',
                      style:
                      const TextStyle(
                        fontSize: 38,
                        fontWeight:
                        FontWeight
                            .bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(
              height: 25,
            ),

            // ==========================================
            // BADGES
            // ==========================================

            const Text(
              'Badges',
              style: TextStyle(
                fontSize: 22,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 12,
            ),

            if (_badges.isEmpty)
              Card(
                child: Padding(
                  padding:
                  const EdgeInsets
                      .all(18),
                  child: Text(
                    'Complete 7 consecutive '
                        'study days to earn your '
                        'first badge! 🏅',
                    textAlign:
                    TextAlign.center,
                  ),
                ),
              ),

            for (final badge
            in _badges)
              Card(
                child: ListTile(
                  leading:
                  const Icon(
                    Icons
                        .emoji_events_outlined,
                    size: 35,
                  ),
                  title: Text(
                    badge,
                    style:
                    const TextStyle(
                      fontWeight:
                      FontWeight
                          .bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),

            const SizedBox(
              height: 20,
            ),

            // ==========================================
            // MOTIVATION
            // ==========================================

            Card(
              child: Padding(
                padding:
                const EdgeInsets.all(
                  18,
                ),
                child: Text(
                  _getMessage(
                    _currentStreak,
                  ),
                  textAlign:
                  TextAlign.center,
                  style:
                  const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMessage(
      int streak) {
    if (streak >= 100) {
      return 'Amazing! You have reached '
          '100 consecutive study days! 🥇';
    }

    if (streak >= 30) {
      return 'Excellent! You are on a '
          '30-day learning journey! 🥈';
    }

    if (streak >= 7) {
      return 'Great job! You reached '
          'the 7-day learner badge! 🏅';
    }

    if (streak > 0) {
      return 'Keep going! Study again tomorrow '
          'to continue your streak.';
    }

    return 'Start studying today to begin '
        'your streak!';
  }
}