import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'quiz_generator_screen.dart';
import 'subjects_screen.dart';

class TodaysTaskScreen extends StatefulWidget {
  const TodaysTaskScreen({super.key});

  @override
  State<TodaysTaskScreen> createState() => _TodaysTaskScreenState();
}

class _TodaysTaskScreenState extends State<TodaysTaskScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  bool _isLoading = true;
  bool _isStartingQuiz = false;

  List<Map<String, dynamic>> _subjects = [];

  String? _selectedSubject;
  String? _selectedSubjectId;

  bool _taskCompleted = false;

  int? _lastScore;
  int? _lastTotal;

  static const int _passPercentage = 70;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  // ============================================================
  // LOAD SUBJECTS
  // ============================================================

  Future<void> _loadSubjects() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final data = await _supabase
          .from('subjects')
          .select('id, name')
          .order('created_at', ascending: true);

      final loadedSubjects = <Map<String, dynamic>>[];

      for (final item in data) {
        final name = item['name']?.toString().trim();

        if (name != null && name.isNotEmpty) {
          loadedSubjects.add({
            'id': item['id'],
            'name': name,
          });
        }
      }

      if (!mounted) return;

      if (loadedSubjects.isEmpty) {
        setState(() {
          _subjects = [];
          _selectedSubject = null;
          _selectedSubjectId = null;
          _isLoading = false;
        });

        return;
      }

      // ==========================================================
      // AUTOMATIC SUBJECT SELECTION
      // ==========================================================

      final now = DateTime.now();

      final today = DateTime(
        now.year,
        now.month,
        now.day,
      );

      final startDate = DateTime(2026, 1, 1);

      final daysSinceStart =
          today.difference(startDate).inDays;

      final selectedIndex =
          daysSinceStart % loadedSubjects.length;

      final selectedSubject =
      loadedSubjects[selectedIndex];

      setState(() {
        _subjects = loadedSubjects;

        _selectedSubject =
            selectedSubject['name']?.toString();

        _selectedSubjectId =
            selectedSubject['id']?.toString();

        _isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'Error loading subjects: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Could not load subjects.\n\n$e',
      );
    }
  }

  // ============================================================
  // START TODAY'S QUIZ
  // ============================================================

  Future<void> _startTodaysQuiz() async {
    if (_selectedSubject == null ||
        _selectedSubject!.trim().isEmpty) {
      _showMessage(
        'No subject is available for today.',
      );
      return;
    }

    if (_isStartingQuiz) {
      return;
    }

    setState(() {
      _isStartingQuiz = true;
    });

    try {
      // ==========================================================
      // OPEN YOUR EXISTING QUIZ SCREEN
      // ==========================================================

      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => QuizScreen(
            subjectName: _selectedSubject,
          ),
        ),
      );

      if (!mounted) return;

      setState(() {
        _isStartingQuiz = false;
      });

      // ==========================================================
      // CHECK QUIZ RESULT
      // ==========================================================

      if (result == null) {
        return;
      }

      if (result is Map) {
        final scoreValue = result['score'];
        final totalValue = result['total'];

        int? score;
        int? total;

        if (scoreValue is int) {
          score = scoreValue;
        } else if (scoreValue is num) {
          score = scoreValue.toInt();
        }

        if (totalValue is int) {
          total = totalValue;
        } else if (totalValue is num) {
          total = totalValue.toInt();
        }

        if (score != null &&
            total != null &&
            total > 0) {
          await _processQuizResult(
            score: score,
            total: total,
          );
        }
      }
    } catch (e) {
      debugPrint(
        'Error starting quiz: $e',
      );

      if (!mounted) return;

      setState(() {
        _isStartingQuiz = false;
      });

      _showMessage(
        'Could not start quiz.\n\n$e',
      );
    }
  }

  // ============================================================
  // PROCESS QUIZ RESULT
  // ============================================================

  Future<void> _processQuizResult({
    required int score,
    required int total,
  }) async {
    final percentage =
    ((score / total) * 100).round();

    if (!mounted) return;

    setState(() {
      _lastScore = score;
      _lastTotal = total;
    });

    // ==========================================================
    // PASS
    // ==========================================================

    if (percentage >= _passPercentage) {
      await _completeTask(
        score: score,
        total: total,
      );

      return;
    }

    // ==========================================================
    // FAIL
    // ==========================================================

    setState(() {
      _taskCompleted = false;
    });

    _showMessage(
      'Quiz score: $score/$total ($percentage%).\n'
          'You need $_passPercentage% to complete today\'s task.\n'
          'Please review the subject and try again.',
    );
  }

  // ============================================================
  // COMPLETE TASK
  // ============================================================

  Future<void> _completeTask({
    required int score,
    required int total,
  }) async {
    if (_selectedSubjectId == null) {
      _showMessage(
        'Subject information is missing.',
      );
      return;
    }

    try {
      // ==========================================================
      // SAVE RESULT TO SUPABASE
      // ==========================================================

      final today = DateTime.now();

      final dateString =
          '${today.year.toString().padLeft(4, '0')}-'
          '${today.month.toString().padLeft(2, '0')}-'
          '${today.day.toString().padLeft(2, '0')}';

      // ==========================================================
      // TRY TO UPDATE TODAY'S TASK
      // ==========================================================

      final existingTask = await _supabase
          .from('daily_tasks')
          .select('id')
          .eq('task_date', dateString)
          .eq('subject_id', _selectedSubjectId!)
          .limit(1);

      if (existingTask.isNotEmpty) {
        await _supabase
            .from('daily_tasks')
            .update({
          'status': 'completed',
          'quiz_score': score,
          'quiz_total': total,
          'completed_at':
          DateTime.now().toIso8601String(),
        })
            .eq(
          'id',
          existingTask.first['id'],
        );
      } else {
        // ========================================================
        // CREATE TASK RECORD IF IT DOES NOT EXIST
        // ========================================================

        await _supabase
            .from('daily_tasks')
            .insert({
          'task_date': dateString,
          'subject_id': _selectedSubjectId,
          'status': 'completed',
          'quiz_score': score,
          'quiz_total': total,
          'completed_at':
          DateTime.now().toIso8601String(),
        });
      }

      if (!mounted) return;

      setState(() {
        _taskCompleted = true;
        _lastScore = score;
        _lastTotal = total;
      });

      final percentage =
      ((score / total) * 100).round();

      _showMessage(
        '🎉 Today\'s task completed!\n'
            'Quiz score: $score/$total ($percentage%)',
      );
    } catch (e) {
      debugPrint(
        'Error saving completed task: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Quiz passed, but the task could not be saved.\n\n$e',
      );
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Today\'s Task',
        ),
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  // ============================================================
  // BODY
  // ============================================================

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_subjects.isEmpty) {
      return _buildNoSubjects();
    }

    return RefreshIndicator(
      onRefresh: _loadSubjects,
      child: SingleChildScrollView(
        physics:
        const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),

            // ==================================================
            // ICON
            // ==================================================

            Icon(
              _taskCompleted
                  ? Icons.check_circle_outline
                  : Icons.today_outlined,
              size: 75,
            ),

            const SizedBox(height: 15),

            // ==================================================
            // TITLE
            // ==================================================

            Text(
              _taskCompleted
                  ? 'Today\'s Task Completed'
                  : 'Today\'s Study Task',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              _formatDate(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 30),

            // ==================================================
            // SUBJECT CARD
            // ==================================================

            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    const Icon(
                      Icons.menu_book_outlined,
                      size: 55,
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      'Today\'s Subject',
                      style: TextStyle(
                        fontSize: 17,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      _selectedSubject ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'This subject was selected automatically '
                          'by the system.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ==================================================
            // TASK CARD
            // ==================================================

            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 28,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Your Task',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    Text(
                      'Study $_selectedSubject today.',
                      style: const TextStyle(
                        fontSize: 18,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'After studying, take the quiz. '
                          'The system will decide whether '
                          'today\'s task is completed based '
                          'on your quiz result.',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ==================================================
            // STATUS
            // ==================================================

            _buildStatusCard(),

            const SizedBox(height: 25),

            // ==================================================
            // QUIZ BUTTON
            // ==================================================

            SizedBox(
              height: 55,
              child: ElevatedButton.icon(
                onPressed:
                _taskCompleted ||
                    _isStartingQuiz
                    ? null
                    : _startTodaysQuiz,
                icon: _isStartingQuiz
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child:
                  CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Icon(
                  Icons.quiz_outlined,
                ),
                label: Text(
                  _isStartingQuiz
                      ? 'Opening Quiz...'
                      : _taskCompleted
                      ? 'Task Completed'
                      : _lastScore != null
                      ? 'Try Quiz Again'
                      : 'Take Today\'s Quiz',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            // ==================================================
            // QUIZ RESULT
            // ==================================================

            if (_lastScore != null &&
                _lastTotal != null)
              _buildLastResult(),

            const SizedBox(height: 20),

            // ==================================================
            // INFORMATION
            // ==================================================

            Card(
              child: Padding(
                padding:
                const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 32,
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Automatic Daily Assignment',
                      textAlign:
                      TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'The system selects one subject '
                          'from your added subjects each day. '
                          'You do not need to select the subject.',
                      textAlign:
                      TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // STATUS CARD
  // ============================================================

  Widget _buildStatusCard() {
    if (_taskCompleted) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle,
                size: 40,
              ),

              const SizedBox(width: 15),

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Task Completed',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Excellent! You passed today\'s quiz.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_lastScore != null &&
        _lastTotal != null) {
      final percentage =
      ((_lastScore! / _lastTotal!) * 100)
          .round();

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const Icon(
                Icons.warning_amber_outlined,
                size: 40,
              ),

              const SizedBox(width: 15),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Task Not Completed',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'Score: $_lastScore/$_lastTotal '
                          '($percentage%)\n'
                          'Pass mark: $_passPercentage%',
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      'Review the subject and try the quiz again.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const Icon(
              Icons.pending_outlined,
              size: 40,
            ),

            const SizedBox(width: 15),

            const Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    'Task Pending',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 5),

                  Text(
                    'Study the subject and complete the quiz.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // LAST QUIZ RESULT
  // ============================================================

  Widget _buildLastResult() {
    final score = _lastScore!;
    final total = _lastTotal!;

    final percentage =
    ((score / total) * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Latest Quiz Result',
              style: TextStyle(
                fontSize: 20,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              '$score / $total',
              style: const TextStyle(
                fontSize: 34,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              '$percentage%',
              style: const TextStyle(
                fontSize: 20,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              percentage >= _passPercentage
                  ? 'Passed'
                  : 'Not passed — try again',
              style: TextStyle(
                fontWeight:
                FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // NO SUBJECTS
  // ============================================================

  Widget _buildNoSubjects() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.menu_book_outlined,
              size: 80,
            ),

            const SizedBox(height: 25),

            const Text(
              'No Subjects Found',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 27,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Please add at least one subject '
                  'from My Subjects first.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
              ),
            ),

            const SizedBox(height: 25),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                    const SubjectsScreen(),
                  ),
                ).then((_) {
                  _loadSubjects();
                });
              },
              icon: const Icon(
                Icons.arrow_back,
              ),
              label: const Text(
                'Go to Subjects',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DATE
  // ============================================================

  String _formatDate() {
    final now = DateTime.now();

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[now.month - 1]} '
        '${now.day}, ${now.year}';
  }
}