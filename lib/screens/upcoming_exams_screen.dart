import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UpcomingExamsScreen extends StatefulWidget {
  const UpcomingExamsScreen({super.key});

  @override
  State<UpcomingExamsScreen> createState() =>
      _UpcomingExamsScreenState();
}

class _UpcomingExamsScreenState
    extends State<UpcomingExamsScreen> {
  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // STATE
  // ============================================================

  bool _isLoading = true;

  List<Map<String, dynamic>> _exams = [];

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  // ============================================================
  // LOAD EXAMS
  // ============================================================

  Future<void> _loadExams() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final data = await _supabase
          .from('exams')
          .select(
        'id, subject_name, exam_date, exam_time, created_at',
      )
          .order(
        'exam_date',
        ascending: true,
      );

      if (!mounted) return;

      setState(() {
        _exams = List<Map<String, dynamic>>.from(
          data,
        );

        _isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'Error loading exams: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Could not load exams.\n\n$e',
      );
    }
  }

  // ============================================================
  // ADD EXAM
  // ============================================================

  Future<void> _showAddExamDialog() async {
    final subjectController =
    TextEditingController();

    final timeController =
    TextEditingController();

    DateTime? selectedDate;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder:
              (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Add Exam',
              ),

              content:
              SingleChildScrollView(
                child: Column(
                  mainAxisSize:
                  MainAxisSize.min,
                  children: [
                    // ==========================================
                    // SUBJECT
                    // ==========================================

                    TextField(
                      controller:
                      subjectController,
                      textCapitalization:
                      TextCapitalization
                          .sentences,
                      decoration:
                      const InputDecoration(
                        labelText:
                        'Subject',
                        hintText:
                        'Example: Mathematics',
                        prefixIcon:
                        Icon(
                          Icons
                              .menu_book_outlined,
                        ),
                        border:
                        OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    // ==========================================
                    // DATE
                    // ==========================================

                    InkWell(
                      onTap: () async {
                        final now =
                        DateTime.now();

                        final picked =
                        await showDatePicker(
                          context:
                          dialogContext,
                          initialDate:
                          selectedDate ??
                              now,
                          firstDate:
                          DateTime(
                            now.year,
                            now.month,
                            now.day,
                          ),
                          lastDate:
                          DateTime(
                            now.year + 5,
                            12,
                            31,
                          ),
                        );

                        if (picked != null) {
                          setDialogState(() {
                            selectedDate =
                                picked;
                          });
                        }
                      },
                      child:
                      InputDecorator(
                        decoration:
                        const InputDecoration(
                          labelText:
                          'Exam Date',
                          prefixIcon:
                          Icon(
                            Icons
                                .calendar_today_outlined,
                          ),
                          border:
                          OutlineInputBorder(),
                        ),
                        child: Text(
                          selectedDate ==
                              null
                              ? 'Select exam date'
                              : _formatDate(
                            selectedDate!,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    // ==========================================
                    // TIME
                    // ==========================================

                    TextField(
                      controller:
                      timeController,
                      decoration:
                      const InputDecoration(
                        labelText:
                        'Exam Time (optional)',
                        hintText:
                        'Example: 10:00 AM',
                        prefixIcon:
                        Icon(
                          Icons
                              .access_time_outlined,
                        ),
                        border:
                        OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                // ============================================
                // CANCEL
                // ============================================

                TextButton(
                  onPressed: () {
                    Navigator.of(
                      dialogContext,
                    ).pop();
                  },
                  child:
                  const Text(
                    'Cancel',
                  ),
                ),

                // ============================================
                // ADD
                // ============================================

                ElevatedButton(
                  onPressed: () async {
                    final subject =
                    subjectController
                        .text
                        .trim();

                    final examTime =
                    timeController
                        .text
                        .trim();

                    if (subject.isEmpty) {
                      _showMessage(
                        'Please enter the subject.',
                      );
                      return;
                    }

                    if (selectedDate ==
                        null) {
                      _showMessage(
                        'Please select the exam date.',
                      );
                      return;
                    }

                    Navigator.of(
                      dialogContext,
                    ).pop();

                    await _addExam(
                      subject,
                      selectedDate!,
                      examTime,
                    );
                  },
                  child:
                  const Text(
                    'Add Exam',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    subjectController.dispose();
    timeController.dispose();
  }

  // ============================================================
  // INSERT EXAM
  // ============================================================

  Future<void> _addExam(
      String subject,
      DateTime date,
      String time,
      ) async {
    try {
      await _supabase
          .from('exams')
          .insert({
        'subject_name': subject,
        'exam_date':
        _databaseDate(date),
        'exam_time':
        time.isEmpty ? null : time,
      });

      if (!mounted) return;

      _showMessage(
        'Exam added successfully.',
      );

      await _loadExams();
    } catch (e) {
      debugPrint(
        'Error adding exam: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Could not add exam.\n\n$e',
      );
    }
  }

  // ============================================================
  // DELETE EXAM
  // ============================================================

  Future<void> _deleteExam(
      Map<String, dynamic> exam) async {
    final id = exam['id'];

    if (id == null) {
      _showMessage(
        'Invalid exam ID.',
      );
      return;
    }

    final confirmed =
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Delete Exam?',
          ),
          content: Text(
            'Do you want to delete the '
                '${exam['subject_name']} exam?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(false);
              },
              child:
              const Text(
                'Cancel',
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop(true);
              },
              child:
              const Text(
                'Delete',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _supabase
          .from('exams')
          .delete()
          .eq('id', id);

      if (!mounted) return;

      _showMessage(
        'Exam deleted.',
      );

      await _loadExams();
    } catch (e) {
      debugPrint(
        'Error deleting exam: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Could not delete exam.\n\n$e',
      );
    }
  }

  // ============================================================
  // DATE FOR DATABASE
  // ============================================================

  String _databaseDate(
      DateTime date) {
    final month =
    date.month.toString().padLeft(
      2,
      '0',
    );

    final day =
    date.day.toString().padLeft(
      2,
      '0',
    );

    return '${date.year}-$month-$day';
  }

  // ============================================================
  // DISPLAY DATE
  // ============================================================

  String _formatDate(
      DateTime date) {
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

    return '${months[date.month - 1]} '
        '${date.day}, '
        '${date.year}';
  }

  // ============================================================
  // PARSE DATABASE DATE
  // ============================================================

  DateTime? _parseDate(
      dynamic value) {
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
  // DAYS UNTIL EXAM
  // ============================================================

  String _daysUntilExam(
      DateTime examDate) {
    final today =
    DateTime.now();

    final todayOnly = DateTime(
      today.year,
      today.month,
      today.day,
    );

    final examOnly = DateTime(
      examDate.year,
      examDate.month,
      examDate.day,
    );

    final difference =
        examOnly.difference(
          todayOnly,
        ).inDays;

    if (difference < 0) {
      return 'Exam completed';
    }

    if (difference == 0) {
      return 'Today';
    }

    if (difference == 1) {
      return 'Tomorrow';
    }

    return '$difference days left';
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
        content: Text(
          message,
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
      BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Upcoming Exams',
        ),
        actions: [
          IconButton(
            onPressed:
            _isLoading
                ? null
                : _loadExams,
            icon: const Icon(
              Icons.refresh,
            ),
            tooltip:
            'Refresh',
          ),
        ],
      ),

      floatingActionButton:
      FloatingActionButton.extended(
        onPressed:
        _showAddExamDialog,
        icon: const Icon(
          Icons.add,
        ),
        label: const Text(
          'Add Exam',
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
        child:
        CircularProgressIndicator(),
      );
    }

    if (_exams.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh:
      _loadExams,
      child: ListView(
        padding:
        const EdgeInsets.all(20),
        children: [
          // ====================================================
          // HEADER
          // ====================================================

          const Icon(
            Icons.event_outlined,
            size: 75,
          ),

          const SizedBox(
            height: 15,
          ),

          const Text(
            'Upcoming Exams',
            textAlign:
            TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight:
              FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          const Text(
            'Your upcoming examination schedule.',
            textAlign:
            TextAlign.center,
            style: TextStyle(
              fontSize: 16,
            ),
          ),

          const SizedBox(
            height: 30,
          ),

          // ====================================================
          // EXAM COUNT
          // ====================================================

          Card(
            child: Padding(
              padding:
              const EdgeInsets.all(
                18,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons
                        .assignment_outlined,
                    size: 35,
                  ),

                  const SizedBox(
                    width: 15,
                  ),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                      children: [
                        const Text(
                          'Scheduled Exams',
                          style:
                          TextStyle(
                            fontSize:
                            18,
                            fontWeight:
                            FontWeight
                                .bold,
                          ),
                        ),

                        const SizedBox(
                          height: 5,
                        ),

                        Text(
                          '${_exams.length} exam(s) scheduled',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(
            height: 20,
          ),

          // ====================================================
          // EXAM LIST
          // ====================================================

          for (int i = 0;
          i < _exams.length;
          i++)
            _buildExamCard(
              _exams[i],
              i,
            ),

          const SizedBox(
            height: 90,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EXAM CARD
  // ============================================================

  Widget _buildExamCard(
      Map<String, dynamic> exam,
      int index,
      ) {
    final subject =
        exam['subject_name']
            ?.toString() ??
            'Unknown Subject';

    final date =
    _parseDate(
      exam['exam_date'],
    );

    final time =
        exam['exam_time']
            ?.toString() ??
            '';

    final daysText =
    date == null
        ? 'Date unavailable'
        : _daysUntilExam(
      date,
    );

    return Card(
      margin:
      const EdgeInsets.only(
        bottom: 14,
      ),

      child: Padding(
        padding:
        const EdgeInsets.all(
          18,
        ),

        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment
              .start,

          children: [
            // ==================================================
            // SUBJECT + DELETE
            // ==================================================

            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration:
                  BoxDecoration(
                    shape:
                    BoxShape.circle,
                    color: Theme.of(
                      context,
                    )
                        .colorScheme
                        .primaryContainer,
                  ),
                  child:
                  const Icon(
                    Icons
                        .menu_book_outlined,
                  ),
                ),

                const SizedBox(
                  width: 14,
                ),

                Expanded(
                  child: Text(
                    subject,
                    style:
                    const TextStyle(
                      fontSize: 20,
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),
                ),

                IconButton(
                  onPressed:
                      () => _deleteExam(
                    exam,
                  ),
                  icon:
                  const Icon(
                    Icons
                        .delete_outline,
                  ),
                  tooltip:
                  'Delete exam',
                ),
              ],
            ),

            const SizedBox(
              height: 18,
            ),

            // ==================================================
            // DATE
            // ==================================================

            Row(
              children: [
                const Icon(
                  Icons
                      .calendar_today_outlined,
                  size: 22,
                ),

                const SizedBox(
                  width: 10,
                ),

                Expanded(
                  child: Text(
                    date == null
                        ? 'Date unavailable'
                        : _formatDate(
                      date,
                    ),
                    style:
                    const TextStyle(
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: 10,
            ),

            // ==================================================
            // TIME
            // ==================================================

            if (time.isNotEmpty)
              Row(
                children: [
                  const Icon(
                    Icons
                        .access_time_outlined,
                    size: 22,
                  ),

                  const SizedBox(
                    width: 10,
                  ),

                  Text(
                    time,
                    style:
                    const TextStyle(
                      fontSize: 16,
                    ),
                  ),
                ],
              ),

            if (time.isNotEmpty)
              const SizedBox(
                height: 10,
              ),

            // ==================================================
            // DAYS LEFT
            // ==================================================

            Container(
              width:
              double.infinity,
              padding:
              const EdgeInsets
                  .symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration:
              BoxDecoration(
                borderRadius:
                BorderRadius.circular(
                  10,
                ),
                color: Theme.of(
                  context,
                )
                    .colorScheme
                    .surfaceContainerHighest,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons
                        .event_available_outlined,
                    size: 20,
                  ),

                  const SizedBox(
                    width: 8,
                  ),

                  Text(
                    daysText,
                    style:
                    const TextStyle(
                      fontWeight:
                      FontWeight.bold,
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
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding:
        const EdgeInsets.all(
          30,
        ),

        child: Column(
          mainAxisAlignment:
          MainAxisAlignment
              .center,

          children: [
            const Icon(
              Icons
                  .event_busy_outlined,
              size: 80,
            ),

            const SizedBox(
              height: 25,
            ),

            const Text(
              'No Upcoming Exams',
              textAlign:
              TextAlign.center,
              style: TextStyle(
                fontSize: 27,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 12,
            ),

            const Text(
              'You have not added any exams yet.',
              textAlign:
              TextAlign.center,
              style: TextStyle(
                fontSize: 17,
              ),
            ),

            const SizedBox(
              height: 25,
            ),

            ElevatedButton.icon(
              onPressed:
              _showAddExamDialog,
              icon: const Icon(
                Icons.add,
              ),
              label: const Text(
                'Add Your First Exam',
              ),
            ),
          ],
        ),
      ),
    );
  }
}