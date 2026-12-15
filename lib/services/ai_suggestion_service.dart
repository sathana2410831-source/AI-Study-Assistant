import 'package:supabase_flutter/supabase_flutter.dart';

class AiSuggestionService {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // CURRENT USER
  // ============================================================

  String? get _userId {
    return _supabase.auth.currentUser?.id;
  }

  // ============================================================
  // GET SUGGESTIONS
  // ============================================================

  Future<List<String>> getSuggestions() async {
    final userId = _userId;

    if (userId == null) {
      return [
        'Please login to receive personalized suggestions.',
      ];
    }

    final suggestions = <String>[];

    // ==========================================================
    // 1. SUBJECTS
    // ==========================================================

    List<dynamic> subjects = [];

    try {
      subjects = await _supabase
          .from('subjects')
          .select('id, name, created_at')
          .eq('user_id', userId)
          .order(
        'created_at',
        ascending: true,
      );
    } catch (e) {
      // Continue even if subjects cannot be loaded.
    }

    if (subjects.isEmpty) {
      return [
        'Add subjects to receive personalized study suggestions.',
        'Upload your study materials to get better recommendations.',
      ];
    }

    // ==========================================================
    // 2. CHECK TODAY'S STUDY
    // ==========================================================

    try {
      final today = _databaseDate(
        DateTime.now(),
      );

      final todayStudy = await _supabase
          .from('study_streaks')
          .select('id')
          .eq('user_id', userId)
          .eq('study_date', today)
          .limit(1);

      if (todayStudy.isEmpty) {
        suggestions.add(
          'You haven\'t studied today. Complete today\'s study task.',
        );
      }
    } catch (e) {
      // Ignore and continue.
    }

    // ==========================================================
    // 3. CHECK QUIZ RESULTS
    // ==========================================================

    try {
      final quizResults = await _supabase
          .from('quiz_results')
          .select(
        'subject_name, topic, score, total_questions, created_at',
      )
          .eq('user_id', userId)
          .order(
        'created_at',
        ascending: false,
      )
          .limit(10);

      if (quizResults.isNotEmpty) {
        for (final result in quizResults) {
          final score =
          _toInt(result['score']);

          final total =
          _toInt(result['total_questions']);

          if (score == null ||
              total == null ||
              total == 0) {
            continue;
          }

          final percentage =
          ((score / total) * 100).round();

          final subject =
          result['subject_name']
              ?.toString()
              .trim();

          final topic =
          result['topic']
              ?.toString()
              .trim();

          if (subject == null ||
              subject.isEmpty) {
            continue;
          }

          // ----------------------------------------------------
          // POOR SCORE
          // ----------------------------------------------------

          if (percentage < 50) {
            if (topic != null &&
                topic.isNotEmpty) {
              suggestions.add(
                'You scored $percentage% in $topic. Revise $topic and attempt another quiz.',
              );
            } else {
              suggestions.add(
                'You scored $percentage% in $subject. Revise this subject and attempt another quiz.',
              );
            }

            break;
          }

          // ----------------------------------------------------
          // AVERAGE SCORE
          // ----------------------------------------------------

          if (percentage < 70) {
            if (topic != null &&
                topic.isNotEmpty) {
              suggestions.add(
                'Review $topic in $subject and practice more questions.',
              );
            } else {
              suggestions.add(
                'Review $subject and practice more questions.',
              );
            }

            break;
          }
        }
      }
    } catch (e) {
      // Quiz results are optional.
    }

    // ==========================================================
    // 4. CHECK UPCOMING EXAMS
    // ==========================================================

    try {
      final exams = await _supabase
          .from('exams')
          .select(
        'subject_name, exam_date',
      )
          .eq('user_id', userId)
          .gte(
        'exam_date',
        _databaseDate(
          DateTime.now(),
        ),
      )
          .order(
        'exam_date',
        ascending: true,
      )
          .limit(5);

      if (exams.isNotEmpty) {
        final exam =
            exams.first;

        final subject =
        exam['subject_name']
            ?.toString()
            .trim();

        final examDate =
        _parseDate(
          exam['exam_date'],
        );

        if (subject != null &&
            subject.isNotEmpty &&
            examDate != null) {
          final today = _dateOnly(
            DateTime.now(),
          );

          final days =
              examDate
                  .difference(today)
                  .inDays;

          if (days >= 0 &&
              days <= 7) {
            suggestions.insert(
              0,
              'Exam in $days day${days == 1 ? '' : 's'}: Prioritize $subject.',
            );

            suggestions.insert(
              1,
              'Practice questions and revise $subject.',
            );
          }
        }
      }
    } catch (e) {
      // Exams are optional.
    }

    // ==========================================================
    // 5. STUDY MATERIAL
    // ==========================================================

    try {
      final materials = await _supabase
          .from('study_materials')
          .select('id, subject_name, file_name')
          .eq('user_id', userId)
          .limit(10);

      if (materials.isEmpty) {
        suggestions.add(
          'Upload your study materials to get more personalized recommendations.',
        );
      }
    } catch (e) {
      // Table may not exist yet.
    }

    // ==========================================================
    // 6. SUBJECT BASED SUGGESTION
    // ==========================================================

    if (suggestions.length < 3) {
      final firstSubject =
      subjects.first['name']
          ?.toString()
          .trim();

      if (firstSubject != null &&
          firstSubject.isNotEmpty) {
        suggestions.add(
          'Continue studying $firstSubject.',
        );

        suggestions.add(
          'Practice 10 MCQs on $firstSubject.',
        );
      }
    }

    // ==========================================================
    // 7. DEFAULT SUGGESTIONS
    // ==========================================================

    if (suggestions.isEmpty) {
      suggestions.add(
        'Continue studying your subjects regularly.',
      );

      suggestions.add(
        'Take a quiz to test your understanding.',
      );

      suggestions.add(
        'Upload study materials for better recommendations.',
      );
    }

    // ==========================================================
    // REMOVE DUPLICATES
    // ==========================================================

    final uniqueSuggestions =
    <String>[];

    for (final suggestion
    in suggestions) {
      if (!uniqueSuggestions
          .contains(suggestion)) {
        uniqueSuggestions.add(
          suggestion,
        );
      }
    }

    // Maximum 5 suggestions.
    return uniqueSuggestions
        .take(5)
        .toList();
  }

  // ============================================================
  // INTEGER HELPER
  // ============================================================

  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(
      value?.toString() ?? '',
    );
  }

  // ============================================================
  // DATE
  // ============================================================

  DateTime _dateOnly(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day,
    );
  }

  // ============================================================
  // PARSE DATE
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
  // DATABASE DATE
  // ============================================================

  String _databaseDate(DateTime date) {
    final month =
    date.month
        .toString()
        .padLeft(2, '0');

    final day =
    date.day
        .toString()
        .padLeft(2, '0');

    return '${date.year}-$month-$day';
  }
}