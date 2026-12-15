import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  // =====================================================
  // CONTROLLERS
  // =====================================================

  final TextEditingController _messageController =
  TextEditingController();

  final ScrollController _scrollController =
  ScrollController();

  // =====================================================
  // SUPABASE
  // =====================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // =====================================================
  // CHAT
  // =====================================================

  final List<Map<String, String>> _messages = [];

  // =====================================================
  // SUBJECTS
  // =====================================================

  final List<Map<String, dynamic>> _subjects = [];

  Map<String, dynamic>? _selectedSubject;

  // =====================================================
  // DOCUMENTS
  // =====================================================

  final List<String> _documents = [];

  String? _selectedDocument;

  String _selectedDocumentText = '';

  // =====================================================
  // STATES
  // =====================================================

  bool _isLoading = false;

  bool _isLoadingSubjects = true;

  bool _isLoadingDocuments = false;

  bool _isLoadingDocumentText = false;

  // =====================================================
  // GEMINI
  // =====================================================

  late final GenerativeModel _model;

  final String _apiKey =
  const String.fromEnvironment('GEMINI_API_KEY');

  // =====================================================
  // INIT
  // =====================================================

  @override
  void initState() {
    super.initState();

    _initializeGemini();

    _messages.add({
      'role': 'ai',
      'message':
      'Hello! 👋 I am your AI Study Assistant.\n\n'
          'You can ask general study questions or select '
          'a subject and PDF to ask questions about your '
          'study material.',
    });

    _loadSubjects();
  }

  // =====================================================
  // GEMINI INITIALIZATION
  // =====================================================

  void _initializeGemini() {
    _model = GenerativeModel(
      model: 'gemini-3.6-flash',
      apiKey: _apiKey,
    );
  }

  // =====================================================
  // LOAD SUBJECTS
  // =====================================================

  Future<void> _loadSubjects() async {
    try {
      debugPrint('Loading subjects from Supabase...');

      final data = await _supabase
          .from('subjects')
          .select()
          .order(
        'created_at',
        ascending: true,
      );

      debugPrint(
        'SUBJECTS FROM SUPABASE: $data',
      );

      if (!mounted) return;

      setState(() {
        _subjects.clear();

        for (final subject in data) {
          _subjects.add(
            Map<String, dynamic>.from(subject),
          );
        }

        _isLoadingSubjects = false;
      });

      debugPrint(
        'TOTAL SUBJECTS: ${_subjects.length}',
      );
    } catch (e) {
      debugPrint(
        'SUBJECT LOAD ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoadingSubjects = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not load subjects: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // SAFE SUBJECT NAME
  // =====================================================

  String _safeSubjectName(
      String subjectName,
      ) {
    return subjectName
        .replaceAll('/', '_')
        .replaceAll('\\', '_');
  }

  // =====================================================
  // SELECT SUBJECT
  // =====================================================

  Future<void> _selectSubject(
      Map<String, dynamic>? subject,
      ) async {
    // -----------------------------------------------
    // GENERAL CHAT
    // -----------------------------------------------

    if (subject == null) {
      setState(() {
        _selectedSubject = null;

        _selectedDocument = null;

        _selectedDocumentText = '';

        _documents.clear();
      });

      return;
    }

    // -----------------------------------------------
    // SELECTED SUBJECT
    // -----------------------------------------------

    final String subjectName =
    subject['name'].toString();

    setState(() {
      _selectedSubject = subject;

      _selectedDocument = null;

      _selectedDocumentText = '';

      _documents.clear();

      _isLoadingDocuments = true;
    });

    try {
      final files = await _supabase
          .storage
          .from('study-materials')
          .list(
        path: _safeSubjectName(
          subjectName,
        ),
      );

      if (!mounted) return;

      final List<String> pdfFiles = [];

      for (final file in files) {
        final String fileName = file.name;

        if (fileName.isEmpty) {
          continue;
        }

        final String extension =
        fileName.split('.').last.toLowerCase();

        if (extension == 'pdf') {
          pdfFiles.add(fileName);
        }
      }

      setState(() {
        _documents.clear();

        _documents.addAll(pdfFiles);

        _isLoadingDocuments = false;
      });
    } catch (e) {
      debugPrint(
        'DOCUMENT LOAD ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoadingDocuments = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not load PDFs: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // SELECT PDF
  // =====================================================

  Future<void> _selectDocument(
      String? fileName,
      ) async {
    if (fileName == null) {
      setState(() {
        _selectedDocument = null;

        _selectedDocumentText = '';
      });

      return;
    }

    if (_selectedSubject == null) {
      return;
    }

    setState(() {
      _selectedDocument = fileName;

      _selectedDocumentText = '';

      _isLoadingDocumentText = true;
    });

    try {
      final String subjectName =
      _selectedSubject!['name'].toString();

      final String safeSubjectName =
      _safeSubjectName(subjectName);

      final String filePath =
          '$safeSubjectName/$fileName';

      debugPrint(
        'Downloading PDF: $filePath',
      );

      final Uint8List pdfBytes =
      await _supabase.storage
          .from('study-materials')
          .download(filePath);

      final String extractedText =
      await _extractPdfText(pdfBytes);

      if (!mounted) return;

      setState(() {
        _selectedDocumentText =
            extractedText;

        _isLoadingDocumentText = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            extractedText.trim().isEmpty
                ? 'No readable text found in this PDF.'
                : 'PDF loaded successfully. AI can now use this document.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        'PDF LOAD ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoadingDocumentText = false;

        _selectedDocumentText = '';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not read PDF: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // EXTRACT PDF TEXT
  // =====================================================

  Future<String> _extractPdfText(
      Uint8List bytes,
      ) async {
    final PdfDocument document =
    PdfDocument(
      inputBytes: bytes,
    );

    try {
      final String text =
      PdfTextExtractor(
        document,
      ).extractText();

      return text;
    } finally {
      document.dispose();
    }
  }

  // =====================================================
  // SEND MESSAGE
  // =====================================================

  Future<void> _sendMessage() async {
    final String question =
    _messageController.text.trim();

    if (question.isEmpty ||
        _isLoading) {
      return;
    }

    if (_apiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gemini API key is not configured.',
          ),
        ),
      );

      return;
    }

    _messageController.clear();

    setState(() {
      _messages.add({
        'role': 'user',
        'message': question,
      });

      _isLoading = true;
    });

    _scrollToBottom();

    try {
      String prompt;

      // =================================================
      // PDF CHAT
      // =================================================

      if (_selectedSubject != null &&
          _selectedDocument != null &&
          _selectedDocumentText
              .trim()
              .isNotEmpty) {
        final String subjectName =
        _selectedSubject!['name']
            .toString();

        const int maxTextLength = 60000;

        String documentText =
            _selectedDocumentText;

        if (documentText.length >
            maxTextLength) {
          documentText =
              documentText.substring(
                0,
                maxTextLength,
              );
        }

        prompt = '''
You are an AI Study Assistant.

SUBJECT:
$subjectName

STUDY MATERIAL:
${_selectedDocument!}

DOCUMENT CONTENT:
-------------------------
$documentText
-------------------------

STUDENT QUESTION:
$question

Instructions:
- Answer using the provided study material first.
- Explain in simple student-friendly language.
- Give examples when useful.
- Break difficult concepts into steps.
- Do not invent information.
- If the answer is not found in the PDF, clearly tell the student.
- You may use general knowledge only when necessary.
- Clearly distinguish general knowledge from information found in the PDF.
''';
      }

      // =================================================
      // SUBJECT CHAT WITHOUT PDF
      // =================================================

      else if (_selectedSubject != null) {
        final String subjectName =
        _selectedSubject!['name']
            .toString();

        prompt = '''
You are an AI Study Assistant.

The student is studying:

SUBJECT:
$subjectName

STUDENT QUESTION:
$question

Instructions:
- Help the student understand this subject.
- Explain concepts simply.
- Give examples.
- Break difficult concepts into smaller steps.
- Help with revision and problem solving.
- Do not make up information.
- If you are unsure, say so.
''';
      }

      // =================================================
      // GENERAL CHAT
      // =================================================

      else {
        prompt = '''
You are an AI Study Assistant.

Help the student with general studies.

STUDENT QUESTION:
$question

Instructions:
- Explain concepts in simple language.
- Give examples when useful.
- Break difficult topics into smaller parts.
- Teach step by step.
- Help with definitions, explanations, revision,
  examples and problem solving.
- Do not make up information.
- If you are unsure, say so.
- Keep the response student-friendly.
''';
      }

      // =================================================
      // GEMINI
      // =================================================

      final response =
      await _model.generateContent([
        Content.text(prompt),
      ]);

      final String answer =
          response.text?.trim() ??
              'Sorry, I could not generate an answer.';

      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'ai',
          'message': answer,
        });

        _isLoading = false;
      });

      _scrollToBottom();
    } catch (e) {
      debugPrint(
        'GEMINI ERROR: $e',
      );

      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'ai',
          'message':
          'Sorry, something went wrong.\n\n$e',
        });

        _isLoading = false;
      });

      _scrollToBottom();
    }
  }

  // =====================================================
  // SCROLL
  // =====================================================

  void _scrollToBottom() {
    WidgetsBinding.instance
        .addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }

      _scrollController.animateTo(
        _scrollController
            .position
            .maxScrollExtent,
        duration:
        const Duration(
          milliseconds: 300,
        ),
        curve: Curves.easeOut,
      );
    });
  }

  // =====================================================
  // CLEAR PDF
  // =====================================================

  void _clearDocument() {
    setState(() {
      _selectedDocument = null;

      _selectedDocumentText = '';
    });
  }

  // =====================================================
  // DISPOSE
  // =====================================================

  @override
  void dispose() {
    _messageController.dispose();

    _scrollController.dispose();

    super.dispose();
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(
      BuildContext context,
      ) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            CircleAvatar(
              radius: 18,
              child: Icon(
                Icons.smart_toy_outlined,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'AI Study Assistant',
            ),
          ],
        ),
      ),

      body: Column(
        children: [
          // =================================================
          // SUBJECT + PDF SELECTOR
          // =================================================

          _buildMaterialSelector(),

          // =================================================
          // CHAT
          // =================================================

          Expanded(
            child: ListView.builder(
              controller:
              _scrollController,
              padding:
              const EdgeInsets.all(16),
              itemCount:
              _messages.length,
              itemBuilder:
                  (context, index) {
                final message =
                _messages[index];

                final bool isUser =
                    message['role'] ==
                        'user';

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints:
                    BoxConstraints(
                      maxWidth:
                      MediaQuery.of(
                        context,
                      ).size.width *
                          0.80,
                    ),
                    margin:
                    const EdgeInsets.only(
                      bottom: 12,
                    ),
                    padding:
                    const EdgeInsets.all(
                      14,
                    ),
                    decoration:
                    BoxDecoration(
                      color: isUser
                          ? Theme.of(
                        context,
                      )
                          .colorScheme
                          .primaryContainer
                          : Theme.of(
                        context,
                      )
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius:
                      BorderRadius.circular(
                        18,
                      ),
                    ),
                    child: Text(
                      message['message'] ??
                          '',
                      style:
                      const TextStyle(
                        fontSize: 16,
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // =================================================
          // AI THINKING
          // =================================================

          if (_isLoading)
            const Padding(
              padding:
              EdgeInsets.only(
                left: 16,
                right: 16,
                bottom: 8,
              ),
              child: Align(
                alignment:
                Alignment.centerLeft,
                child: Text(
                  'AI is thinking...',
                ),
              ),
            ),

          // =================================================
          // MESSAGE INPUT
          // =================================================

          SafeArea(
            child: Padding(
              padding:
              const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller:
                      _messageController,
                      textInputAction:
                      TextInputAction.send,
                      onSubmitted: (_) {
                        _sendMessage();
                      },
                      decoration:
                      InputDecoration(
                        hintText:
                        'Ask anything...',
                        border:
                        OutlineInputBorder(
                          borderRadius:
                          BorderRadius
                              .circular(
                            25,
                          ),
                        ),
                        contentPadding:
                        const EdgeInsets
                            .symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(
                    width: 8,
                  ),

                  CircleAvatar(
                    child: IconButton(
                      icon:
                      const Icon(
                        Icons.send,
                      ),
                      onPressed:
                      _isLoading
                          ? null
                          : _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // MATERIAL SELECTOR
  // =====================================================

  Widget _buildMaterialSelector() {
    return Container(
      width: double.infinity,
      padding:
      const EdgeInsets.fromLTRB(
        12,
        8,
        12,
        8,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context)
                .dividerColor,
          ),
        ),
      ),
      child: Column(
        children: [
          // =================================================
          // SUBJECT
          // =================================================

          Row(
            children: [
              const Icon(
                Icons.menu_book_outlined,
                size: 22,
              ),

              const SizedBox(
                width: 8,
              ),

              const Text(
                'Subject:',
                style: TextStyle(
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                width: 8,
              ),

              Expanded(
                child:
                _isLoadingSubjects
                    ? const SizedBox(
                  height: 30,
                  child:
                  Center(
                    child:
                    LinearProgressIndicator(),
                  ),
                )
                    : DropdownButton<
                    String>(
                  value:
                  _selectedSubject == null
                      ? 'general'
                      : _selectedSubject![
                  'id']
                      .toString(),
                  isExpanded:
                  true,
                  underline:
                  const SizedBox(),

                  items: [
                    const DropdownMenuItem<
                        String>(
                      value:
                      'general',
                      child: Text(
                        'General Chat',
                      ),
                    ),

                    ..._subjects.map(
                          (
                          subject,
                          ) {
                        return DropdownMenuItem<
                            String>(
                          value:
                          subject[
                          'id']
                              .toString(),
                          child:
                          Text(
                            subject[
                            'name']
                                .toString(),
                            overflow:
                            TextOverflow
                                .ellipsis,
                          ),
                        );
                      },
                    ),
                  ],

                  onChanged:
                      (value) {
                    if (value ==
                        null ||
                        value ==
                            'general') {
                      _selectSubject(
                        null,
                      );
                      return;
                    }

                    Map<
                        String,
                        dynamic>?
                    selected;

                    for (final subject
                    in _subjects) {
                      if (subject[
                      'id']
                          .toString() ==
                          value) {
                        selected =
                            subject;
                        break;
                      }
                    }

                    _selectSubject(
                      selected,
                    );
                  },
                ),
              ),
            ],
          ),

          // =================================================
          // PDF
          // =================================================

          if (_selectedSubject !=
              null)
            Row(
              children: [
                const Icon(
                  Icons
                      .picture_as_pdf_outlined,
                  size: 22,
                ),

                const SizedBox(
                  width: 8,
                ),

                const Text(
                  'PDF:',
                  style: TextStyle(
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),

                const SizedBox(
                  width: 8,
                ),

                Expanded(
                  child:
                  _isLoadingDocuments
                      ? const SizedBox(
                    height: 30,
                    child:
                    Center(
                      child:
                      LinearProgressIndicator(),
                    ),
                  )
                      : _documents
                      .isEmpty
                      ? const Text(
                    'No PDF files',
                  )
                      : DropdownButton<
                      String>(
                    value:
                    _selectedDocument,
                    isExpanded:
                    true,
                    hint:
                    const Text(
                      'Select study material',
                    ),
                    underline:
                    const SizedBox(),
                    items:
                    _documents
                        .map(
                          (
                          fileName,
                          ) {
                        return DropdownMenuItem<
                            String>(
                          value:
                          fileName,
                          child:
                          Text(
                            fileName,
                            maxLines:
                            1,
                            overflow:
                            TextOverflow
                                .ellipsis,
                          ),
                        );
                      },
                    ).toList(),
                    onChanged:
                    _selectDocument,
                  ),
                ),

                if (_selectedDocument !=
                    null)
                  IconButton(
                    tooltip:
                    'Remove PDF',
                    icon:
                    const Icon(
                      Icons.close,
                    ),
                    onPressed:
                    _clearDocument,
                  ),
              ],
            ),

          // =================================================
          // READING PDF
          // =================================================

          if (_isLoadingDocumentText)
            const Padding(
              padding:
              EdgeInsets.only(
                top: 6,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child:
                    CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(
                    width: 8,
                  ),
                  Text(
                    'Reading study material...',
                  ),
                ],
              ),
            ),

          // =================================================
          // PDF LOADED
          // =================================================

          if (_selectedDocument !=
              null &&
              !_isLoadingDocumentText &&
              _selectedDocumentText
                  .isNotEmpty)
            Padding(
              padding:
              const EdgeInsets.only(
                top: 6,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                  ),
                  const SizedBox(
                    width: 6,
                  ),
                  Expanded(
                    child: Text(
                      'AI is using $_selectedDocument',
                      maxLines: 1,
                      overflow:
                      TextOverflow.ellipsis,
                      style:
                      const TextStyle(
                        fontSize: 13,
                        fontWeight:
                        FontWeight.w500,
                      ),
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