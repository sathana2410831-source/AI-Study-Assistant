import 'package:flutter/material.dart';

import '../services/notification_service.dart';

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() =>
      _ReminderScreenState();
}

class _ReminderScreenState
    extends State<ReminderScreen> {

  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController
  _subjectController =
  TextEditingController();

  final TextEditingController
  _titleController =
  TextEditingController();

  // ============================================================
  // STATE
  // ============================================================

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  bool _isSaving = false;

  // ============================================================
  // SELECT DATE
  // ============================================================

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final selected =
    await showDatePicker(
      context: context,
      firstDate: now,
      lastDate:
      now.add(
        const Duration(days: 365),
      ),
      initialDate: now,
    );

    if (selected == null) {
      return;
    }

    setState(() {
      _selectedDate = selected;
    });
  }

  // ============================================================
  // SELECT TIME
  // ============================================================

  Future<void> _selectTime() async {
    final selected =
    await showTimePicker(
      context: context,
      initialTime:
      TimeOfDay.now(),
    );

    if (selected == null) {
      return;
    }

    setState(() {
      _selectedTime = selected;
    });
  }

  // ============================================================
  // SET REMINDER
  // ============================================================

  Future<void> _setReminder() async {
    final subject =
    _subjectController.text.trim();

    final title =
    _titleController.text.trim();

    if (subject.isEmpty) {
      _showMessage(
        'Please enter a subject.',
      );
      return;
    }

    if (title.isEmpty) {
      _showMessage(
        'Please enter a reminder title.',
      );
      return;
    }

    if (_selectedDate == null) {
      _showMessage(
        'Please select a date.',
      );
      return;
    }

    if (_selectedTime == null) {
      _showMessage(
        'Please select a time.',
      );
      return;
    }

    final now = DateTime.now();

    final reminderDateTime =
    DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    if (reminderDateTime.isBefore(now)) {
      _showMessage(
        'Please select a future date and time.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final notificationId =
          DateTime.now()
              .millisecondsSinceEpoch ~/
              1000;

      await NotificationService.instance
          .scheduleReminder(
        id: notificationId,
        title: title,
        body:
        'Time to study $subject!',
        dateTime:
        reminderDateTime,
      );

      if (!mounted) return;

      _showMessage(
        'Reminder set successfully!',
      );

      _subjectController.clear();
      _titleController.clear();

      setState(() {
        _selectedDate = null;
        _selectedTime = null;
      });
    } catch (e) {
      debugPrint(
        'Reminder error: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Could not set reminder.\n\n$e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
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
        content:
        Text(message),
      ),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _subjectController.dispose();
    _titleController.dispose();

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
      BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title:
        const Text(
          'Study Reminder',
        ),
      ),

      body: SafeArea(
        child:
        SingleChildScrollView(
          padding:
          const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment
                .stretch,

            children: [
              const SizedBox(
                height: 20,
              ),

              const Icon(
                Icons
                    .notifications_active_outlined,
                size: 70,
              ),

              const SizedBox(
                height: 20,
              ),

              const Text(
                'Set a Study Reminder',

                textAlign:
                TextAlign.center,

                style:
                TextStyle(
                  fontSize: 26,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              const Text(
                'Choose when you want AI Study Assistant '
                    'to remind you to study.',

                textAlign:
                TextAlign.center,
              ),

              const SizedBox(
                height: 30,
              ),

              // ==================================================
              // SUBJECT
              // ==================================================

              TextField(
                controller:
                _subjectController,

                enabled:
                !_isSaving,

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

              // ==================================================
              // TITLE
              // ==================================================

              TextField(
                controller:
                _titleController,

                enabled:
                !_isSaving,

                decoration:
                const InputDecoration(
                  labelText:
                  'Reminder Title',

                  hintText:
                  'Example: Revise Calculus',

                  prefixIcon:
                  Icon(
                    Icons
                        .edit_note_outlined,
                  ),

                  border:
                  OutlineInputBorder(),
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              // ==================================================
              // DATE
              // ==================================================

              OutlinedButton.icon(
                onPressed:
                _isSaving
                    ? null
                    : _selectDate,

                icon:
                const Icon(
                  Icons
                      .calendar_today_outlined,
                ),

                label:
                Text(
                  _selectedDate == null
                      ? 'Select Date'
                      : '${_selectedDate!.day}/'
                      '${_selectedDate!.month}/'
                      '${_selectedDate!.year}',
                ),
              ),

              const SizedBox(
                height: 12,
              ),

              // ==================================================
              // TIME
              // ==================================================

              OutlinedButton.icon(
                onPressed:
                _isSaving
                    ? null
                    : _selectTime,

                icon:
                const Icon(
                  Icons
                      .access_time_outlined,
                ),

                label:
                Text(
                  _selectedTime == null
                      ? 'Select Time'
                      : _selectedTime!
                      .format(context),
                ),
              ),

              const SizedBox(
                height: 30,
              ),

              // ==================================================
              // SET REMINDER
              // ==================================================

              SizedBox(
                height: 52,

                child:
                ElevatedButton.icon(
                  onPressed:
                  _isSaving
                      ? null
                      : _setReminder,

                  icon:
                  _isSaving
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child:
                    CircularProgressIndicator(
                      strokeWidth:
                      2,
                    ),
                  )
                      : const Icon(
                    Icons
                        .notifications_active_outlined,
                  ),

                  label:
                  Text(
                    _isSaving
                        ? 'Setting Reminder...'
                        : 'Set Reminder',
                  ),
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
}