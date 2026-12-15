import 'dart:convert';
import '../services/streak_service.dart';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class QuizScreen extends StatefulWidget {
  // ============================================================
  // OPTIONAL SUBJECT
  // ============================================================

  final String? subjectName;

  // ============================================================
  // OPTIONAL STUDY MATERIAL
  // ============================================================

  final String? documentText;

  // ============================================================
  // TODAY'S TASK MODE
  //
  // true  = topic is generated automatically
  // false = user chooses topic
  // ============================================================

  final bool isTodaysTaskQuiz;

  const QuizScreen({
    super.key,
    this.subjectName,
    this.documentText,
    this.isTodaysTaskQuiz = false,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // GEMINI
  // ============================================================

  final String _apiKey =
  const String.fromEnvironment(
    'GEMINI_API_KEY',
  );

  late final GenerativeModel _model;

  // ============================================================
  // CONTROLLER
  // ============================================================

  final TextEditingController _topicController =
  TextEditingController();

  // ============================================================
  // SUBJECTS
  // ============================================================

  final List<String> _subjects = [];

  String? _selectedSubject;

  bool _isLoadingSubjects = true;

  // ============================================================
  // QUIZ SETTINGS
  // ============================================================

  String _selectedLevel = 'Medium';

  int _questionCount = 10;

  int _timeMinutes = 10;

  // ============================================================
  // QUIZ STATE
  // ============================================================

  bool _isGenerating = false;

  bool _quizStarted = false;

  bool _quizCompleted = false;

  int _currentQuestion = 0;

  int _remainingSeconds = 0;

  DateTime? _quizEndTime;

  // ============================================================
  // QUIZ DATA
  // ============================================================

  List<Map<String, dynamic>> _questions = [];

  final Map<int, int> _selectedAnswers = {};

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    // ----------------------------------------------------------
    // GEMINI MODEL
    // ----------------------------------------------------------

    _model = GenerativeModel(
      model: 'gemini-3.6-flash',
      apiKey: _apiKey,
    );

    // ----------------------------------------------------------
    // SUBJECT PASSED FROM TODAY'S TASK
    // ----------------------------------------------------------

    if (widget.subjectName != null &&
        widget.subjectName!.trim().isNotEmpty) {
      _selectedSubject =
          widget.subjectName!.trim();
    }

    // ----------------------------------------------------------
    // LOAD SUBJECTS
    // ----------------------------------------------------------

    _loadSubjects();
  }

  // ============================================================
  // LOAD SUBJECTS
  // ============================================================

  Future<void> _loadSubjects() async {
    try {
      final data = await _supabase
          .from('subjects')
          .select('name')
          .order(
        'created_at',
        ascending: true,
      );

      if (!mounted) return;

      final loadedSubjects = <String>[];

      for (final item in data) {
        final name =
        item['name']?.toString().trim();

        if (name != null &&
            name.isNotEmpty) {
          loadedSubjects.add(name);
        }
      }

      setState(() {
        _subjects.clear();
        _subjects.addAll(
          loadedSubjects,
        );

        // ------------------------------------------------------
        // KEEP SUBJECT IF PASSED FROM TODAY'S TASK
        // ------------------------------------------------------

        if (_selectedSubject != null &&
            !_subjects.contains(
              _selectedSubject,
            )) {
          _selectedSubject = null;
        }

        _isLoadingSubjects = false;
      });
    } catch (e) {
      debugPrint(
        'Could not load subjects: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoadingSubjects = false;
      });

      _showMessage(
        'Could not load subjects.\n\n$e',
      );
    }
  }

  // ============================================================
  // GENERATE QUIZ
  // ============================================================

  Future<void> _generateQuiz() async {
    // ----------------------------------------------------------
    // CHECK SUBJECT
    // ----------------------------------------------------------

    if (_selectedSubject == null ||
        _selectedSubject!.trim().isEmpty) {
      _showMessage(
        'Please select a subject.',
      );
      return;
    }

    // ----------------------------------------------------------
    // TOPIC
    // ----------------------------------------------------------

    String topic =
    _topicController.text.trim();

    // ----------------------------------------------------------
    // TODAY'S TASK MODE
    //
    // User does NOT have to enter a topic.
    // The AI automatically creates questions
    // from the selected subject.
    // ----------------------------------------------------------

    if (widget.isTodaysTaskQuiz) {
      if (topic.isEmpty) {
        topic =
        'General concepts and important topics '
            'from $_selectedSubject';
      }
    } else {
      // --------------------------------------------------------
      // NORMAL QUIZ MODE
      // --------------------------------------------------------

      if (topic.isEmpty) {
        _showMessage(
          'Please enter a topic or chapter.',
        );
        return;
      }
    }

    // ----------------------------------------------------------
    // CHECK API KEY
    // ----------------------------------------------------------

    if (_apiKey.trim().isEmpty) {
      _showMessage(
        'Gemini API key is not configured.\n\n'
            'Run the app using:\n'
            'flutter run --dart-define=GEMINI_API_KEY=YOUR_KEY',
      );
      return;
    }

    setState(() {
      _isGenerating = true;
    });

    try {
      // ========================================================
      // STUDY MATERIAL
      // ========================================================

      String studyMaterial = '';

      if (widget.documentText != null &&
          widget.documentText!
              .trim()
              .isNotEmpty) {
        studyMaterial =
            widget.documentText!.trim();

        // Prevent very large requests.
        if (studyMaterial.length > 50000) {
          studyMaterial =
              studyMaterial.substring(
                0,
                50000,
              );
        }
      }

      // ========================================================
      // QUIZ TYPE
      // ========================================================

      final quizType =
      widget.isTodaysTaskQuiz
          ? 'This is a Today\'s Task quiz. '
          'The student is being tested on the subject assigned for today.'
          : 'This is a normal user-created quiz.';

      // ========================================================
      // PROMPT
      // ========================================================

      final prompt = '''
You are an AI Study Assistant quiz generator.

$quizType

Create a multiple-choice quiz for a student.

SUBJECT:
$_selectedSubject

TOPIC:
$topic

DIFFICULTY:
$_selectedLevel

NUMBER OF QUESTIONS:
$_questionCount

TIME LIMIT:
$_timeMinutes minutes

IMPORTANT RULES:

1. Generate EXACTLY $_questionCount questions.

2. Every question must have exactly 4 options.

3. Only ONE option can be correct.

4. Do NOT reveal the correct answer in the question.

5. Do NOT write "correct answer" inside the question.

6. The student must be able to answer the question without seeing the answer.

7. The answer must be represented using an integer.

8. Answer values:
   0 = option A
   1 = option B
   2 = option C
   3 = option D

9. Every question must have an explanation.

10. Questions must match the selected difficulty.

11. Questions should test understanding.

12. Avoid duplicate questions.

13. If study material is provided, use it as the primary source.

14. Do not contradict the study material.

15. If study material is not provided, use reliable general knowledge.

16. Return ONLY valid JSON.

17. Do NOT use Markdown.

18. Do NOT use code fences.

19. Do NOT write anything before or after the JSON.

Return exactly this structure:

{
  "questions": [
    {
      "question": "Question text",
      "options": [
        "Option A",
        "Option B",
        "Option C",
        "Option D"
      ],
      "answer": 0,
      "explanation": "Explanation"
    }
  ]
}

STUDY MATERIAL:
--------------------
$studyMaterial
--------------------

Generate the quiz now.
''';

      // ========================================================
      // GEMINI REQUEST
      // ========================================================

      final response =
      await _model.generateContent([
        Content.text(prompt),
      ]);

      final responseText =
          response.text?.trim() ?? '';

      if (responseText.isEmpty) {
        throw Exception(
          'Gemini returned an empty response.',
        );
      }

      debugPrint(
        'Gemini response received.',
      );

      // ========================================================
      // CLEAN JSON
      // ========================================================

      final jsonText =
      _cleanJsonResponse(
        responseText,
      );

      // ========================================================
      // DECODE JSON
      // ========================================================

      final decoded =
      jsonDecode(jsonText);

      if (decoded is! Map) {
        throw Exception(
          'Invalid JSON returned by AI.',
        );
      }

      final questionsData =
      decoded['questions'];

      if (questionsData is! List) {
        throw Exception(
          'AI response does not contain questions.',
        );
      }

      // ========================================================
      // QUESTION COUNT
      // ========================================================

      if (questionsData.length !=
          _questionCount) {
        throw Exception(
          'AI generated '
              '${questionsData.length} questions '
              'instead of $_questionCount.',
        );
      }

      // ========================================================
      // VALIDATE QUESTIONS
      // ========================================================

      final parsedQuestions =
      <Map<String, dynamic>>[];

      for (int i = 0;
      i < questionsData.length;
      i++) {
        final item =
        questionsData[i];

        if (item is! Map) {
          throw Exception(
            'Invalid question ${i + 1}.',
          );
        }

        final question =
        Map<String, dynamic>.from(
          item,
        );

        // ------------------------------------------------------
        // QUESTION TEXT
        // ------------------------------------------------------

        final questionText =
        question['question']
            ?.toString()
            .trim();

        if (questionText == null ||
            questionText.isEmpty) {
          throw Exception(
            'Question ${i + 1} is empty.',
          );
        }

        // ------------------------------------------------------
        // OPTIONS
        // ------------------------------------------------------

        final optionsData =
        question['options'];

        if (optionsData is! List ||
            optionsData.length != 4) {
          throw Exception(
            'Question ${i + 1} must have exactly 4 options.',
          );
        }

        final options =
        optionsData
            .map(
              (e) => e.toString().trim(),
        )
            .toList();

        for (final option in options) {
          if (option.isEmpty) {
            throw Exception(
              'Question ${i + 1} contains an empty option.',
            );
          }
        }

        // ------------------------------------------------------
        // ANSWER
        // ------------------------------------------------------

        final answerData =
        question['answer'];

        int? answer;

        if (answerData is int) {
          answer = answerData;
        } else if (answerData is num) {
          answer = answerData.toInt();
        } else if (answerData is String) {
          answer =
              int.tryParse(answerData);
        }

        if (answer == null ||
            answer < 0 ||
            answer > 3) {
          throw Exception(
            'Invalid answer for question ${i + 1}.',
          );
        }

        // ------------------------------------------------------
        // EXPLANATION
        // ------------------------------------------------------

        final explanation =
            question['explanation']
                ?.toString()
                .trim() ??
                '';

        parsedQuestions.add({
          'question': questionText,
          'options': options,
          'answer': answer,
          'explanation': explanation.isEmpty
              ? 'No explanation available.'
              : explanation,
        });
      }

      // ========================================================
      // START QUIZ
      // ========================================================

      if (!mounted) return;

      setState(() {
        _questions =
            parsedQuestions;

        _selectedAnswers.clear();

        _currentQuestion = 0;

        _quizStarted = true;

        _quizCompleted = false;

        _remainingSeconds =
            _timeMinutes * 60;

        _quizEndTime =
            DateTime.now().add(
              Duration(
                minutes: _timeMinutes,
              ),
            );

        _isGenerating = false;
      });

      _startTimer();

      _showMessage(
        'Quiz generated successfully!',
      );
    } catch (e) {
      debugPrint(
        'Quiz generation error: $e',
      );

      if (!mounted) return;

      setState(() {
        _isGenerating = false;
      });

      _showMessage(
        'Could not generate quiz.\n\n$e',
      );
    }
  }

  // ============================================================
  // CLEAN JSON
  // ============================================================

  String _cleanJsonResponse(
      String text) {
    var cleaned =
    text.trim();

    // Remove ```json
    if (cleaned
        .toLowerCase()
        .startsWith('```json')) {
      cleaned =
          cleaned.substring(7);
    }

    // Remove ```
    else if (cleaned
        .startsWith('```')) {
      cleaned =
          cleaned.substring(3);
    }

    // Remove closing ```
    if (cleaned.endsWith('```')) {
      cleaned =
          cleaned.substring(
            0,
            cleaned.length - 3,
          );
    }

    return cleaned.trim();
  }

  // ============================================================
  // TIMER
  // ============================================================

  void _startTimer() {
    Future.doWhile(() async {
      await Future.delayed(
        const Duration(
          seconds: 1,
        ),
      );

      if (!mounted ||
          !_quizStarted ||
          _quizCompleted) {
        return false;
      }

      final endTime =
          _quizEndTime;

      if (endTime == null) {
        return false;
      }

      final difference =
      endTime.difference(
        DateTime.now(),
      );

      if (difference.inSeconds <= 0) {
        if (!mounted) {
          return false;
        }

        setState(() {
          _remainingSeconds = 0;
        });

        _finishQuiz(
          timeExpired: true,
        );

        return false;
      }

      if (mounted) {
        setState(() {
          _remainingSeconds =
              difference.inSeconds;
        });
      }

      return true;
    });
  }

  // ============================================================
  // SELECT ANSWER
  // ============================================================

  void _selectAnswer(
      int answerIndex) {
    if (!_quizStarted ||
        _quizCompleted) {
      return;
    }

    setState(() {
      _selectedAnswers[
      _currentQuestion] =
          answerIndex;
    });
  }

  // ============================================================
  // NEXT QUESTION
  // ============================================================

  void _nextQuestion() {
    if (_currentQuestion <
        _questions.length - 1) {
      setState(() {
        _currentQuestion++;
      });
    } else {
      _confirmSubmitQuiz();
    }
  }

  // ============================================================
  // PREVIOUS QUESTION
  // ============================================================

  void _previousQuestion() {
    if (_currentQuestion > 0) {
      setState(() {
        _currentQuestion--;
      });
    }
  }

  // ============================================================
  // CONFIRM SUBMIT
  // ============================================================

  Future<void> _confirmSubmitQuiz() async {
    final unanswered =
        _questions.length -
            _selectedAnswers.length;

    if (unanswered > 0) {
      final shouldSubmit =
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text(
              'Submit Quiz?',
            ),

            content: Text(
              'You have $unanswered '
                  'unanswered question(s).\n\n'
                  'Do you want to submit?',
            ),

            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(
                    dialogContext,
                  ).pop(false);
                },

                child: const Text(
                  'Continue',
                ),
              ),

              ElevatedButton(
                onPressed: () {
                  Navigator.of(
                    dialogContext,
                  ).pop(true);
                },

                child: const Text(
                  'Submit',
                ),
              ),
            ],
          );
        },
      );

      if (shouldSubmit != true) {
        return;
      }
    }

    _finishQuiz();
  }

  // ============================================================
  // FINISH QUIZ
  // ============================================================

  void _finishQuiz({
    bool timeExpired = false,
  }) {
    if (_quizCompleted) {
      return;
    }

    setState(() {
      _quizCompleted = true;
      _quizStarted = false;
    });

    if (timeExpired) {
      _showMessage(
        'Time is up! Quiz submitted.',
      );
    }
  }

  // ============================================================
  // CALCULATE SCORE
  // ============================================================

  int _calculateScore() {
    int score = 0;

    for (int i = 0;
    i < _questions.length;
    i++) {
      final selected =
      _selectedAnswers[i];

      final correct =
      _questions[i]['answer'];

      if (selected == correct) {
        score++;
      }
    }

    return score;
  }

  // ============================================================
  // TIME FORMAT
  // ============================================================

  String _formatTime(
      int seconds) {
    final minutes =
        seconds ~/ 60;

    final remaining =
        seconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remaining.toString().padLeft(2, '0')}';
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
      String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // ============================================================
  // NEW QUIZ
  // ============================================================

  void _newQuiz() {
    setState(() {
      _questions.clear();

      _selectedAnswers.clear();

      _quizStarted = false;

      _quizCompleted = false;

      _currentQuestion = 0;

      _remainingSeconds = 0;

      _quizEndTime = null;

      _isGenerating = false;
    });
  }

  // ============================================================
  // RETURN RESULT TO TODAY'S TASK
  // ============================================================

  void _returnResultToPreviousScreen() {
    final score =
    _calculateScore();

    final total =
        _questions.length;

    final percentage =
    total == 0
        ? 0
        : ((score / total) * 100)
        .round();

    Navigator.pop(
      context,
      {
        'score': score,
        'total': total,
        'percentage': percentage,
        'passed': percentage >= 70,
      },
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
      BuildContext context) {
    if (_quizCompleted) {
      return _buildResultScreen();
    }

    if (_quizStarted) {
      return _buildQuizScreen();
    }

    return _buildQuizSetupScreen();
  }

  // ============================================================
  // SETUP SCREEN
  // ============================================================

  Widget _buildQuizSetupScreen() {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isTodaysTaskQuiz
              ? 'Today\'s Quiz'
              : 'Quiz Generator',
        ),
      ),

      body:
      SingleChildScrollView(
        padding:
        const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.stretch,

          children: [
            const Icon(
              Icons.quiz_outlined,
              size: 70,
            ),

            const SizedBox(
              height: 16,
            ),

            Text(
              widget.isTodaysTaskQuiz
                  ? 'Today\'s Quiz'
                  : 'Create Your Quiz',

              textAlign:
              TextAlign.center,

              style:
              const TextStyle(
                fontSize: 26,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 8,
            ),

            Text(
              widget.isTodaysTaskQuiz
                  ? 'Complete this quiz to finish today\'s study task.'
                  : 'Choose a subject, topic, difficulty, questions and time.',

              textAlign:
              TextAlign.center,
            ),

            const SizedBox(
              height: 30,
            ),

            // ==================================================
            // TODAY'S TASK SUBJECT
            // ==================================================

            if (widget.isTodaysTaskQuiz &&
                _selectedSubject != null)
              Card(
                child: Padding(
                  padding:
                  const EdgeInsets.all(18),

                  child: Column(
                    children: [
                      const Icon(
                        Icons.menu_book_outlined,
                        size: 45,
                      ),

                      const SizedBox(
                        height: 10,
                      ),

                      const Text(
                        'Today\'s Subject',
                        style:
                        TextStyle(
                          fontSize: 16,
                        ),
                      ),

                      const SizedBox(
                        height: 5,
                      ),

                      Text(
                        _selectedSubject!,
                        textAlign:
                        TextAlign.center,

                        style:
                        const TextStyle(
                          fontSize: 24,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ==================================================
            // NORMAL QUIZ SUBJECT
            // ==================================================

            if (!widget.isTodaysTaskQuiz)
              _buildSubjectDropdown(),

            if (!widget.isTodaysTaskQuiz)
              const SizedBox(
                height: 20,
              ),

            // ==================================================
            // TOPIC
            // ==================================================

            if (!widget.isTodaysTaskQuiz)
              TextField(
                controller:
                _topicController,

                enabled:
                !_isGenerating,

                textCapitalization:
                TextCapitalization.sentences,

                decoration:
                const InputDecoration(
                  labelText:
                  'Topic / Chapter',

                  hintText:
                  'Example: Newton Laws',

                  prefixIcon:
                  Icon(
                    Icons.topic_outlined,
                  ),

                  border:
                  OutlineInputBorder(),
                ),
              ),

            if (widget.isTodaysTaskQuiz)
              Card(
                child: Padding(
                  padding:
                  const EdgeInsets.all(16),

                  child: Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                      ),

                      const SizedBox(
                        width: 12,
                      ),

                      Expanded(
                        child: Text(
                          'The system will automatically create questions from today\'s subject.',
                          style:
                          const TextStyle(
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(
              height: 20,
            ),

            // ==================================================
            // DIFFICULTY
            // ==================================================

            DropdownButtonFormField<
                String>(
              value:
              _selectedLevel,

              decoration:
              const InputDecoration(
                labelText:
                'Difficulty',

                prefixIcon:
                Icon(
                  Icons.speed_outlined,
                ),

                border:
                OutlineInputBorder(),
              ),

              items: const [
                DropdownMenuItem(
                  value: 'Easy',
                  child:
                  Text('Easy'),
                ),

                DropdownMenuItem(
                  value: 'Medium',
                  child:
                  Text('Medium'),
                ),

                DropdownMenuItem(
                  value: 'Hard',
                  child:
                  Text('Hard'),
                ),
              ],

              onChanged:
              _isGenerating
                  ? null
                  : (value) {
                if (value ==
                    null) {
                  return;
                }

                setState(() {
                  _selectedLevel =
                      value;
                });
              },
            ),

            const SizedBox(
              height: 20,
            ),

            // ==================================================
            // QUESTIONS
            // ==================================================

            DropdownButtonFormField<
                int>(
              value:
              _questionCount,

              decoration:
              const InputDecoration(
                labelText:
                'Number of Questions',

                prefixIcon:
                Icon(
                  Icons
                      .format_list_numbered,
                ),

                border:
                OutlineInputBorder(),
              ),

              items: const [
                DropdownMenuItem(
                  value: 5,
                  child:
                  Text('5 Questions'),
                ),

                DropdownMenuItem(
                  value: 10,
                  child:
                  Text('10 Questions'),
                ),

                DropdownMenuItem(
                  value: 15,
                  child:
                  Text('15 Questions'),
                ),

                DropdownMenuItem(
                  value: 20,
                  child:
                  Text('20 Questions'),
                ),
              ],

              onChanged:
              _isGenerating
                  ? null
                  : (value) {
                if (value ==
                    null) {
                  return;
                }

                setState(() {
                  _questionCount =
                      value;
                });
              },
            ),

            const SizedBox(
              height: 20,
            ),

            // ==================================================
            // TIME
            // ==================================================

            DropdownButtonFormField<
                int>(
              value:
              _timeMinutes,

              decoration:
              const InputDecoration(
                labelText:
                'Time Limit',

                prefixIcon:
                Icon(
                  Icons.timer_outlined,
                ),

                border:
                OutlineInputBorder(),
              ),

              items: const [
                DropdownMenuItem(
                  value: 5,
                  child:
                  Text('5 minutes'),
                ),

                DropdownMenuItem(
                  value: 10,
                  child:
                  Text('10 minutes'),
                ),

                DropdownMenuItem(
                  value: 15,
                  child:
                  Text('15 minutes'),
                ),

                DropdownMenuItem(
                  value: 20,
                  child:
                  Text('20 minutes'),
                ),

                DropdownMenuItem(
                  value: 30,
                  child:
                  Text('30 minutes'),
                ),
              ],

              onChanged:
              _isGenerating
                  ? null
                  : (value) {
                if (value ==
                    null) {
                  return;
                }

                setState(() {
                  _timeMinutes =
                      value;
                });
              },
            ),

            const SizedBox(
              height: 30,
            ),

            // ==================================================
            // GENERATE
            // ==================================================

            SizedBox(
              height: 55,

              child:
              ElevatedButton.icon(
                onPressed:
                _isGenerating
                    ? null
                    : _generateQuiz,

                icon:
                _isGenerating
                    ? const SizedBox(
                  width: 22,
                  height: 22,

                  child:
                  CircularProgressIndicator(
                    strokeWidth:
                    2,
                  ),
                )
                    : const Icon(
                  Icons
                      .auto_awesome,
                ),

                label:
                Text(
                  _isGenerating
                      ? 'Generating Quiz...'
                      : widget.isTodaysTaskQuiz
                      ? 'Generate Today\'s Quiz'
                      : 'Generate Quiz',

                  style:
                  const TextStyle(
                    fontSize: 17,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SUBJECT DROPDOWN
  // ============================================================

  Widget _buildSubjectDropdown() {
    if (_isLoadingSubjects) {
      return const SizedBox(
        height: 56,

        child: Center(
          child:
          CircularProgressIndicator(),
        ),
      );
    }

    if (_subjects.isEmpty) {
      return Card(
        child: Padding(
          padding:
          const EdgeInsets.all(16),

          child: Column(
            children: [
              const Icon(
                Icons
                    .menu_book_outlined,
                size: 40,
              ),

              const SizedBox(
                height: 8,
              ),

              const Text(
                'No subjects found.',

                style:
                TextStyle(
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 6,
              ),

              const Text(
                'Add a subject first from My Subjects.',

                textAlign:
                TextAlign.center,
              ),

              const SizedBox(
                height: 10,
              ),

              OutlinedButton(
                onPressed:
                _loadSubjects,

                child:
                const Text(
                  'Refresh',
                ),
              ),
            ],
          ),
        ),
      );
    }

    return DropdownButtonFormField<
        String>(
      value:
      _subjects.contains(
        _selectedSubject,
      )
          ? _selectedSubject
          : null,

      decoration:
      const InputDecoration(
        labelText: 'Subject',

        prefixIcon:
        Icon(
          Icons
              .menu_book_outlined,
        ),

        border:
        OutlineInputBorder(),
      ),

      hint:
      const Text(
        'Select a subject',
      ),

      items:
      _subjects.map(
            (subject) {
          return DropdownMenuItem<
              String>(
            value: subject,

            child:
            Text(
              subject,

              overflow:
              TextOverflow
                  .ellipsis,
            ),
          );
        },
      ).toList(),

      onChanged:
      _isGenerating
          ? null
          : (value) {
        setState(() {
          _selectedSubject =
              value;
        });
      },
    );
  }

  // ============================================================
  // QUIZ SCREEN
  // ============================================================

  Widget _buildQuizScreen() {
    final question =
    _questions[
    _currentQuestion];

    final options =
    List<String>.from(
      question['options'],
    );

    final selected =
    _selectedAnswers[
    _currentQuestion];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedSubject ??
              'Quiz',
        ),

        actions: [
          Padding(
            padding:
            const EdgeInsets.only(
              right: 16,
            ),

            child: Center(
              child: Text(
                _formatTime(
                  _remainingSeconds,
                ),

                style:
                const TextStyle(
                  fontWeight:
                  FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),

      body: SafeArea(
        child: Column(
          children: [
            // ==================================================
            // PROGRESS
            // ==================================================

            LinearProgressIndicator(
              value:
              (_currentQuestion +
                  1) /
                  _questions.length,
            ),

            Padding(
              padding:
              const EdgeInsets.all(
                16,
              ),

              child: Row(
                mainAxisAlignment:
                MainAxisAlignment
                    .spaceBetween,

                children: [
                  Text(
                    'Question '
                        '${_currentQuestion + 1} '
                        'of '
                        '${_questions.length}',

                    style:
                    const TextStyle(
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),

                  Row(
                    children: [
                      const Icon(
                        Icons
                            .timer_outlined,
                        size: 20,
                      ),

                      const SizedBox(
                        width: 4,
                      ),

                      Text(
                        _formatTime(
                          _remainingSeconds,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ==================================================
            // QUESTION
            // ==================================================

            Expanded(
              child:
              SingleChildScrollView(
                padding:
                const EdgeInsets
                    .symmetric(
                  horizontal: 20,
                ),

                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment
                      .stretch,

                  children: [
                    Card(
                      child:
                      Padding(
                        padding:
                        const EdgeInsets
                            .all(20),

                        child: Text(
                          question[
                          'question'],

                          style:
                          const TextStyle(
                            fontSize: 19,
                            fontWeight:
                            FontWeight
                                .bold,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 20,
                    ),

                    for (int i = 0;
                    i <
                        options
                            .length;
                    i++)
                      _buildOption(
                        index: i,
                        text:
                        options[i],
                        selected:
                        selected == i,
                      ),
                  ],
                ),
              ),
            ),

            // ==================================================
            // NAVIGATION
            // ==================================================

            Padding(
              padding:
              const EdgeInsets.all(
                16,
              ),

              child: Row(
                children: [
                  if (_currentQuestion >
                      0)
                    Expanded(
                      child:
                      OutlinedButton(
                        onPressed:
                        _previousQuestion,

                        child:
                        const Text(
                          'Previous',
                        ),
                      ),
                    ),

                  if (_currentQuestion >
                      0)
                    const SizedBox(
                      width: 12,
                    ),

                  Expanded(
                    child:
                    ElevatedButton(
                      onPressed:
                      _nextQuestion,

                      child:
                      Text(
                        _currentQuestion ==
                            _questions
                                .length -
                                1
                            ? 'Submit Quiz'
                            : 'Next',
                      ),
                    ),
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
  // OPTION
  // ============================================================

  Widget _buildOption({
    required int index,
    required String text,
    required bool selected,
  }) {
    const letters = [
      'A',
      'B',
      'C',
      'D',
    ];

    return Card(
      margin:
      const EdgeInsets.only(
        bottom: 12,
      ),

      child: InkWell(
        borderRadius:
        BorderRadius.circular(
          12,
        ),

        onTap: () {
          _selectAnswer(index);
        },

        child: Padding(
          padding:
          const EdgeInsets.all(
            14,
          ),

          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,

                alignment:
                Alignment.center,

                decoration:
                BoxDecoration(
                  shape:
                  BoxShape.circle,

                  color: selected
                      ? Theme.of(
                    context,
                  )
                      .colorScheme
                      .primary
                      : Theme.of(
                    context,
                  )
                      .colorScheme
                      .surfaceContainerHighest,
                ),

                child: Text(
                  letters[index],

                  style:
                  TextStyle(
                    fontWeight:
                    FontWeight.bold,

                    color: selected
                        ? Theme.of(
                      context,
                    )
                        .colorScheme
                        .onPrimary
                        : null,
                  ),
                ),
              ),

              const SizedBox(
                width: 14,
              ),

              Expanded(
                child: Text(
                  text,

                  style:
                  const TextStyle(
                    fontSize: 16,
                    height: 1.3,
                  ),
                ),
              ),

              if (selected)
                const Icon(
                  Icons
                      .check_circle,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // RESULT SCREEN
  // ============================================================

  Widget _buildResultScreen() {
    final score =
    _calculateScore();

    final total =
        _questions.length;

    final percentage =
    total == 0
        ? 0
        : ((score / total) * 100)
        .round();

    final passed =
        percentage >= 70;

    return PopScope(
      canPop: false,

      onPopInvokedWithResult:
          (didPop, result) {
        if (didPop) {
          return;
        }

        _returnResultToPreviousScreen();
      },

      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Quiz Result',
          ),
        ),

        body:
        SingleChildScrollView(
          padding:
          const EdgeInsets.all(
            20,
          ),

          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment
                .stretch,

            children: [
              // ==================================================
              // RESULT ICON
              // ==================================================

              Icon(
                passed
                    ? Icons
                    .check_circle_outline
                    : Icons
                    .refresh_outlined,

                size: 80,
              ),

              const SizedBox(
                height: 15,
              ),

              // ==================================================
              // RESULT TITLE
              // ==================================================

              Text(
                passed
                    ? 'Task Completed!'
                    : 'Quiz Completed',

                textAlign:
                TextAlign.center,

                style:
                const TextStyle(
                  fontSize: 28,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              // ==================================================
              // SCORE
              // ==================================================

              Card(
                child:
                Padding(
                  padding:
                  const EdgeInsets
                      .all(24),

                  child: Column(
                    children: [
                      Text(
                        '$score / $total',

                        style:
                        const TextStyle(
                          fontSize: 42,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      Text(
                        '$percentage%',

                        style:
                        const TextStyle(
                          fontSize: 22,
                        ),
                      ),

                      const SizedBox(
                        height: 15,
                      ),

                      Text(
                        passed
                            ? 'You passed the quiz!'
                            : 'You did not reach the 70% pass mark.',

                        textAlign:
                        TextAlign.center,

                        style:
                        const TextStyle(
                          fontSize: 17,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              // ==================================================
              // TASK STATUS
              // ==================================================

              Card(
                child:
                Padding(
                  padding:
                  const EdgeInsets
                      .all(18),

                  child: Row(
                    children: [
                      Icon(
                        passed
                            ? Icons
                            .check_circle
                            : Icons
                            .pending_outlined,

                        size: 40,
                      ),

                      const SizedBox(
                        width: 15,
                      ),

                      Expanded(
                        child:
                        Text(
                          passed
                              ? 'Today\'s task is completed because you scored 70% or above.'
                              : 'Today\'s task is still pending. Study the subject and try the quiz again.',

                          style:
                          const TextStyle(
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(
                height: 25,
              ),

              // ==================================================
              // ANSWER REVIEW
              // ==================================================

              const Text(
                'Answer Review',

                style:
                TextStyle(
                  fontSize: 22,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 12,
              ),

              for (int i = 0;
              i < _questions.length;
              i++)
                _buildReviewCard(i),

              const SizedBox(
                height: 20,
              ),

              // ==================================================
              // RETURN BUTTON
              // ==================================================

              SizedBox(
                height: 55,

                child:
                ElevatedButton.icon(
                  onPressed:
                  _returnResultToPreviousScreen,

                  icon:
                  const Icon(
                    Icons.arrow_back,
                  ),

                  label:
                  const Text(
                    'Return to Today\'s Task',

                    style:
                    TextStyle(
                      fontSize: 16,
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                height: 12,
              ),

              // ==================================================
              // TRY AGAIN
              // ==================================================

              if (!passed)
                OutlinedButton.icon(
                  onPressed:
                  _newQuiz,

                  icon:
                  const Icon(
                    Icons.refresh,
                  ),

                  label:
                  const Text(
                    'Create Another Quiz',
                  ),
                ),

              const SizedBox(
                height: 30,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // REVIEW CARD
  // ============================================================

  Widget _buildReviewCard(
      int index) {
    final question =
    _questions[index];

    final options =
    List<String>.from(
      question['options'],
    );

    final correct =
    question['answer'] as int;

    final selected =
    _selectedAnswers[index];

    final isCorrect =
        selected == correct;

    return Card(
      margin:
      const EdgeInsets.only(
        bottom: 14,
      ),

      child: Padding(
        padding:
        const EdgeInsets.all(
          16,
        ),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment
              .start,

          children: [
            Text(
              'Question ${index + 1}',

              style:
              const TextStyle(
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 8,
            ),

            Text(
              question['question']
                  .toString(),

              style:
              const TextStyle(
                fontSize: 16,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 12,
            ),

            // ==================================================
            // YOUR ANSWER
            // ==================================================

            Container(
              width:
              double.infinity,

              padding:
              const EdgeInsets
                  .all(12),

              decoration:
              BoxDecoration(
                borderRadius:
                BorderRadius
                    .circular(
                  10,
                ),

                color: isCorrect
                    ? Colors.green
                    .withOpacity(
                  0.10,
                )
                    : Colors.red
                    .withOpacity(
                  0.10,
                ),
              ),

              child: Text(
                selected == null
                    ? 'Your answer: Not answered'
                    : 'Your answer: '
                    '${options[selected]}',

                style:
                TextStyle(
                  fontWeight:
                  FontWeight.bold,

                  color: isCorrect
                      ? Colors.green
                      : Colors.red,
                ),
              ),
            ),

            const SizedBox(
              height: 8,
            ),

            // ==================================================
            // CORRECT ANSWER
            // ==================================================

            Text(
              'Correct answer: '
                  '${options[correct]}',

              style:
              const TextStyle(
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 10,
            ),

            // ==================================================
            // EXPLANATION
            // ==================================================

            Container(
              width:
              double.infinity,

              padding:
              const EdgeInsets
                  .all(12),

              decoration:
              BoxDecoration(
                borderRadius:
                BorderRadius
                    .circular(
                  10,
                ),

                color: Theme.of(
                  context,
                )
                    .colorScheme
                    .surfaceContainerHighest,
              ),

              child: Text(
                'Explanation:\n'
                    '${question['explanation']}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _topicController.dispose();

    super.dispose();
  }
}