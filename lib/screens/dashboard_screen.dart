import 'package:flutter/material.dart';

import 'ai_chat_screen.dart';
import 'subjects_screen.dart';
import 'details_screen.dart';
import 'quiz_generator_screen.dart';
import 'todays_task_screen.dart';
import 'upcoming_exams_screen.dart';
import 'streak_screen.dart';
import 'reminder_screen.dart';
import '../services/ai_suggestion_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // ============================================================
  // AI SUGGESTION SERVICE
  // ============================================================

  final AiSuggestionService _suggestionService =
  AiSuggestionService();

  // ============================================================
  // AI SUGGESTIONS
  // ============================================================

  List<String> _suggestions = [];

  bool _loadingSuggestions = true;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadSuggestions();
  }

  // ============================================================
  // LOAD AI SUGGESTIONS
  // ============================================================

  Future<void> _loadSuggestions() async {
    if (mounted) {
      setState(() {
        _loadingSuggestions = true;
      });
    }

    try {
      final suggestions =
      await _suggestionService.getSuggestions();

      if (!mounted) return;

      setState(() {
        _suggestions = suggestions;
        _loadingSuggestions = false;
      });
    } catch (e) {
      debugPrint('AI suggestion error: $e');

      if (!mounted) return;

      setState(() {
        _loadingSuggestions = false;

        _suggestions = [
          'Continue studying your subjects regularly.',
          'Take a quiz to test your understanding.',
          'Upload your study materials for better recommendations.',
        ];
      });
    }
  }

  // ============================================================
  // OPEN SCREEN
  // ============================================================

  Future<void> _openScreen(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => screen,
      ),
    );

    if (!mounted) return;

    await _loadSuggestions();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI Study Assistant',
        ),
        centerTitle: true,
      ),

      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadSuggestions,

          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),

            padding: const EdgeInsets.all(16),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,

              children: [
                // ==================================================
                // WELCOME
                // ==================================================

                const Text(
                  'Welcome to AI Study Assistant!',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Your personalized study companion',
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 24),

                // ==================================================
                // MY SUBJECTS
                // ==================================================

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),

                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.stretch,

                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.menu_book_outlined,
                              size: 30,
                            ),

                            SizedBox(width: 12),

                            Text(
                              'My Subjects',

                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          'Add your subjects and upload '
                              'study materials.',
                        ),

                        const SizedBox(height: 16),

                        ElevatedButton.icon(
                          onPressed: () {
                            _openScreen(
                              const SubjectsScreen(),
                            );
                          },

                          icon: const Icon(
                            Icons.add,
                          ),

                          label: const Text(
                            'Manage Subjects',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // ==================================================
                // AI CHAT
                // ==================================================

                Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(
                        Icons.chat_outlined,
                      ),
                    ),

                    title: const Text(
                      'AI Chat',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: const Text(
                      'Ask questions and get help '
                          'with your studies.',
                    ),

                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      size: 18,
                    ),

                    onTap: () {
                      _openScreen(
                        const AiChatScreen(),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // ==================================================
                // QUIZ GENERATOR
                // ==================================================

                Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(
                        Icons.quiz_outlined,
                      ),
                    ),

                    title: const Text(
                      'Quiz Generator',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: const Text(
                      'Choose a subject and topic '
                          'to generate a quiz.',
                    ),

                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      size: 18,
                    ),

                    onTap: () {
                      _openScreen(
                        const QuizScreen(),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // ==================================================
                // TODAY'S TASK
                // ==================================================

                Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(
                        Icons.today_outlined,
                      ),
                    ),

                    title: const Text(
                      'Today\'s Task',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: const Text(
                      'AI automatically assigns one '
                          'subject for today.',
                    ),

                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      size: 18,
                    ),

                    onTap: () {
                      _openScreen(
                        const TodaysTaskScreen(),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // ==================================================
                // UPCOMING EXAMS
                // ==================================================

                Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(
                        Icons.event_outlined,
                      ),
                    ),

                    title: const Text(
                      'Upcoming Exams',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: const Text(
                      'Add your exam timetable and '
                          'create a study plan.',
                    ),

                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      size: 18,
                    ),

                    onTap: () {
                      _openScreen(
                        const UpcomingExamsScreen(),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // ==================================================
                // STUDY REMINDERS
                // ==================================================

                Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(
                        Icons.notifications_active_outlined,
                      ),
                    ),

                    title: const Text(
                      'Study Reminders',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    subtitle: const Text(
                      'Set reminders for your study sessions.',
                    ),

                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      size: 18,
                    ),

                    onTap: () {
                      _openScreen(
                        const ReminderScreen(),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // ==================================================
                // STUDY STREAK
                // ==================================================

                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),

                    onTap: () {
                      _openScreen(
                        const StreakScreen(),
                      );
                    },

                    child: Padding(
                      padding: const EdgeInsets.all(16),

                      child: Row(
                        children: [
                          const Icon(
                            Icons.local_fire_department_outlined,
                            size: 35,
                          ),

                          const SizedBox(width: 14),

                          const Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,

                              children: [
                                Text(
                                  'Study Streak',

                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight:
                                    FontWeight.bold,
                                  ),
                                ),

                                SizedBox(height: 4),

                                Text(
                                  'Keep studying every day!',
                                ),
                              ],
                            ),
                          ),

                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ==================================================
                // AI SUGGESTIONS
                // ==================================================

                _buildAiSuggestions(),

                const SizedBox(height: 24),

                // ==================================================
                // MY DETAILS
                // ==================================================

                OutlinedButton.icon(
                  onPressed: () {
                    _openScreen(
                      const DetailsScreen(
                        isFirstTime: false,
                      ),
                    );
                  },

                  icon: const Icon(
                    Icons.person_outline,
                  ),

                  label: const Text(
                    'My Details',
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // AI SUGGESTIONS CARD
  // ============================================================

  Widget _buildAiSuggestions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // ======================================================
            // TITLE
            // ======================================================

            const Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  size: 30,
                ),

                SizedBox(width: 12),

                Expanded(
                  child: Text(
                    'AI Suggestions',

                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            const Text(
              'Personalized recommendations based '
                  'on your study activity.',

              style: TextStyle(
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 16),

            // ======================================================
            // LOADING
            // ======================================================

            if (_loadingSuggestions)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),

                  child: CircularProgressIndicator(),
                ),
              )

            // ======================================================
            // EMPTY
            // ======================================================

            else if (_suggestions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(10),

                child: Text(
                  'No suggestions available yet.',
                ),
              )

            // ======================================================
            // SUGGESTIONS
            // ======================================================

            else
              for (
              int i = 0;
              i < _suggestions.length;
              i++
              )
                _buildSuggestionItem(
                  _suggestions[i],
                  i,
                ),

            const SizedBox(height: 8),

            // ======================================================
            // REFRESH
            // ======================================================

            SizedBox(
              width: double.infinity,

              child: OutlinedButton.icon(
                onPressed: _loadingSuggestions
                    ? null
                    : _loadSuggestions,

                icon: const Icon(
                  Icons.refresh,
                ),

                label: const Text(
                  'Refresh Suggestions',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SINGLE SUGGESTION
  // ============================================================

  Widget _buildSuggestionItem(
      String suggestion,
      int index,
      ) {
    IconData icon;

    final lower = suggestion.toLowerCase();

    if (lower.contains('exam')) {
      icon = Icons.event_available_outlined;
    } else if (lower.contains('quiz') ||
        lower.contains('mcq') ||
        lower.contains('practice')) {
      icon = Icons.quiz_outlined;
    } else if (lower.contains('revise') ||
        lower.contains('review')) {
      icon = Icons.menu_book_outlined;
    } else if (lower.contains('upload')) {
      icon = Icons.upload_file_outlined;
    } else if (lower.contains('today')) {
      icon = Icons.today_outlined;
    } else {
      icon = Icons.lightbulb_outline;
    }

    return Container(
      margin: const EdgeInsets.only(
        bottom: 10,
      ),

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),

        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
      ),

      child: Row(
        crossAxisAlignment:
        CrossAxisAlignment.start,

        children: [
          // ========================================================
          // ICON
          // ========================================================

          Container(
            width: 40,
            height: 40,

            decoration: BoxDecoration(
              shape: BoxShape.circle,

              color: Theme.of(context)
                  .colorScheme
                  .primaryContainer,
            ),

            child: Icon(
              icon,
              size: 21,
            ),
          ),

          const SizedBox(width: 12),

          // ========================================================
          // TEXT
          // ========================================================

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,

              children: [
                Text(
                  'Suggestion ${index + 1}',

                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  suggestion,

                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}