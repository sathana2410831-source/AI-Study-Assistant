import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// =====================================================
// GEMINI API KEY
// =====================================================

const String geminiApiKey =
String.fromEnvironment('GEMINI_API_KEY');

// =====================================================
// PDF VIEWER SCREEN
// =====================================================

class PdfViewerScreen extends StatefulWidget {
  final String pdfUrl;
  final String fileName;

  const PdfViewerScreen({
    super.key,
    required this.pdfUrl,
    required this.fileName,
  });

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final GlobalKey<SfPdfViewerState> _pdfViewerKey =
  GlobalKey<SfPdfViewerState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_outline),
            onPressed: () {
              _pdfViewerKey.currentState?.openBookmarkView();
            },
          ),
        ],
      ),
      body: SfPdfViewer.network(
        widget.pdfUrl,
        key: _pdfViewerKey,
      ),
    );
  }
}

// =====================================================
// EXTRACTED TEXT SCREEN
// =====================================================

class ExtractedTextScreen extends StatelessWidget {
  final String fileName;
  final String extractedText;

  const ExtractedTextScreen({
    super.key,
    required this.fileName,
    required this.extractedText,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: extractedText.trim().isEmpty
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No readable text was found in this PDF.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18),
          ),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText(
          extractedText,
          style: const TextStyle(
            fontSize: 16,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

// =====================================================
// AI RESULT SCREEN
// =====================================================

class AiResultScreen extends StatelessWidget {
  final String title;
  final String result;

  const AiResultScreen({
    super.key,
    required this.title,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SelectableText(
          result,
          style: const TextStyle(
            fontSize: 16,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

// =====================================================
// SUBJECTS SCREEN
// =====================================================

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final List<Map<String, dynamic>> subjects = [];

  bool _isLoadingSubjects = true;

  // =====================================================
  // CURRENT USER
  // =====================================================

  User? get _currentUser {
    return _supabase.auth.currentUser;
  }

  String? get _currentUserId {
    return _currentUser?.id;
  }

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  // =====================================================
  // LOAD ONLY CURRENT USER'S SUBJECTS
  // =====================================================

  Future<void> _loadSubjects() async {
    final userId = _currentUserId;

    if (userId == null) {
      if (!mounted) return;

      setState(() {
        _isLoadingSubjects = false;
      });

      return;
    }

    try {
      final data = await _supabase
          .from('subjects')
          .select()
          .eq('user_id', userId)
          .order(
        'created_at',
        ascending: true,
      );

      if (!mounted) return;

      setState(() {
        subjects.clear();

        for (final subject in data) {
          subjects.add(
            Map<String, dynamic>.from(subject),
          );
        }

        _isLoadingSubjects = false;
      });
    } catch (e) {
      debugPrint('Could not load subjects: $e');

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
  // ADD SUBJECT
  // =====================================================

  Future<void> _showAddSubjectDialog() async {
    final userId = _currentUserId;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please login again.',
          ),
        ),
      );
      return;
    }

    final TextEditingController subjectController =
    TextEditingController();

    try {
      await showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text(
              'Add Subject',
            ),
            content: TextField(
              controller: subjectController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Subject Name',
                hintText: 'Example: Mathematics',
                prefixIcon: Icon(
                  Icons.menu_book_outlined,
                ),
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                child: const Text(
                  'Cancel',
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  final subject =
                  subjectController.text.trim();

                  if (subject.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please enter a subject name.',
                        ),
                      ),
                    );
                    return;
                  }

                  final alreadyExists = subjects.any(
                        (existingSubject) =>
                    existingSubject['name']
                        .toString()
                        .toLowerCase() ==
                        subject.toLowerCase(),
                  );

                  if (alreadyExists) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'This subject already exists.',
                        ),
                      ),
                    );
                    return;
                  }

                  try {
                    // IMPORTANT:
                    // Save the current user's ID with the subject.
                    final inserted = await _supabase
                        .from('subjects')
                        .insert({
                      'name': subject,
                      'user_id': userId,
                    })
                        .select()
                        .single();

                    if (!mounted) return;

                    setState(() {
                      subjects.add(
                        Map<String, dynamic>.from(inserted),
                      );
                    });

                    Navigator.of(dialogContext).pop();

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '$subject added successfully.',
                        ),
                      ),
                    );
                  } catch (e) {
                    if (!mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Could not add subject: $e',
                        ),
                      ),
                    );
                  }
                },
                child: const Text(
                  'Add',
                ),
              ),
            ],
          );
        },
      );
    } finally {
      // Dispose only AFTER the dialog has completely closed.
      subjectController.dispose();
    }
  }

  // =====================================================
  // DELETE SUBJECT
  // =====================================================

  Future<void> _deleteSubject(int index) async {
    final userId = _currentUserId;

    if (userId == null) {
      return;
    }

    final subject = subjects[index];

    final int subjectId = subject['id'] as int;

    final String subjectName =
    subject['name'].toString();

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Delete Subject',
          ),
          content: Text(
            'Are you sure you want to delete '
                '"$subjectName"?\n\n'
                'All documents inside this subject '
                'will also be deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text(
                'Cancel',
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text(
                'Delete',
              ),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) {
      return;
    }

    try {
      // User-specific storage folder.
      final safeSubjectName =
      subjectName
          .replaceAll('/', '_')
          .replaceAll('\\', '_');

      final storageFolder =
          '$userId/$safeSubjectName';

      // Delete files belonging to this user and subject.
      final files = await _supabase
          .storage
          .from('study-materials')
          .list(
        path: storageFolder,
      );

      if (files.isNotEmpty) {
        final filePaths = files
            .where(
              (file) => file.name.isNotEmpty,
        )
            .map(
              (file) =>
          '$storageFolder/${file.name}',
        )
            .toList();

        if (filePaths.isNotEmpty) {
          await _supabase
              .storage
              .from('study-materials')
              .remove(filePaths);
        }
      }

      // Delete ONLY this user's subject.
      await _supabase
          .from('subjects')
          .delete()
          .eq('id', subjectId)
          .eq('user_id', userId);

      if (!mounted) return;

      setState(() {
        subjects.removeAt(index);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$subjectName deleted successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not delete subject: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // OPEN SUBJECT
  // =====================================================

  void _openSubject(String subject) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SubjectDetailsScreen(
          subjectName: subject,
        ),
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Subjects',
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddSubjectDialog,
        child: const Icon(
          Icons.add,
        ),
      ),
      body: _isLoadingSubjects
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : subjects.isEmpty
          ? _buildEmptySubjects()
          : _buildSubjectsList(),
    );
  }

  // =====================================================
  // EMPTY SUBJECTS
  // =====================================================

  Widget _buildEmptySubjects() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.menu_book_outlined,
              size: 80,
            ),
            const SizedBox(
              height: 20,
            ),
            const Text(
              'There are no subjects you added',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(
              height: 10,
            ),
            const Text(
              'Add your first subject to start '
                  'organizing your study materials.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(
              height: 25,
            ),
            ElevatedButton.icon(
              onPressed: _showAddSubjectDialog,
              icon: const Icon(
                Icons.add,
              ),
              label: const Text(
                'Add Subject',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // SUBJECT LIST
  // =====================================================

  Widget _buildSubjectsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: subjects.length,
      itemBuilder: (context, index) {
        final subject =
        subjects[index]['name'].toString();

        return Card(
          margin: const EdgeInsets.only(
            bottom: 12,
          ),
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(
                Icons.menu_book_outlined,
              ),
            ),
            title: Text(
              subject,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: const Text(
              'Tap to open subject',
            ),
            trailing: IconButton(
              icon: const Icon(
                Icons.delete_outline,
              ),
              onPressed: () {
                _deleteSubject(index);
              },
            ),
            onTap: () {
              _openSubject(subject);
            },
          ),
        );
      },
    );
  }
}

// =====================================================
// SUBJECT DETAILS SCREEN
// =====================================================

class SubjectDetailsScreen extends StatefulWidget {
  final String subjectName;

  const SubjectDetailsScreen({
    super.key,
    required this.subjectName,
  });

  @override
  State<SubjectDetailsScreen> createState() =>
      _SubjectDetailsScreenState();
}

class _SubjectDetailsScreenState
    extends State<SubjectDetailsScreen> {
  final List<String> uploadedFiles = [];

  bool _isUploading = false;
  bool _isLoadingFiles = true;
  bool _isExtracting = false;
  bool _isGeneratingAi = false;

  final SupabaseClient _supabase =
      Supabase.instance.client;

  User? get _currentUser {
    return _supabase.auth.currentUser;
  }

  String? get _currentUserId {
    return _currentUser?.id;
  }

  @override
  void initState() {
    super.initState();
    _loadUploadedFiles();
  }

  // =====================================================
  // USER-SPECIFIC STORAGE FOLDER
  // =====================================================

  String get _safeSubjectName {
    return widget.subjectName
        .replaceAll('/', '_')
        .replaceAll('\\', '_');
  }

  String get _storageFolder {
    final userId = _currentUserId;

    if (userId == null) {
      return _safeSubjectName;
    }

    return '$userId/$_safeSubjectName';
  }

  // =====================================================
  // LOAD DOCUMENTS FOR CURRENT USER
  // =====================================================

  Future<void> _loadUploadedFiles() async {
    final userId = _currentUserId;

    if (userId == null) {
      if (!mounted) return;

      setState(() {
        _isLoadingFiles = false;
      });

      return;
    }

    try {
      final files = await _supabase
          .storage
          .from('study-materials')
          .list(
        path: _storageFolder,
      );

      if (!mounted) return;

      setState(() {
        uploadedFiles.clear();

        for (final file in files) {
          if (file.name.isNotEmpty) {
            uploadedFiles.add(file.name);
          }
        }

        _isLoadingFiles = false;
      });
    } catch (e) {
      debugPrint(
        'Could not load documents: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoadingFiles = false;
      });
    }
  }

  // =====================================================
  // UPLOAD DOCUMENT
  // =====================================================

  Future<void> _uploadDocument() async {
    final userId = _currentUserId;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please login again.',
          ),
        ),
      );
      return;
    }

    try {
      final result =
      await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.any,
        withData: true,
      );

      if (result == null ||
          result.files.isEmpty) {
        return;
      }

      if (!mounted) return;

      setState(() {
        _isUploading = true;
      });

      int uploadedCount = 0;

      for (final file in result.files) {
        final bytes = file.bytes;

        if (bytes == null) {
          continue;
        }

        final timestamp =
            DateTime.now().millisecondsSinceEpoch;

        // IMPORTANT:
        // userId/subject/file
        final filePath =
            '$_storageFolder/'
            '${timestamp}_${file.name}';

        await _supabase
            .storage
            .from('study-materials')
            .uploadBinary(
          filePath,
          bytes,
          fileOptions: FileOptions(
            contentType: _getContentType(
              file.name,
            ),
            upsert: false,
          ),
        );

        uploadedCount++;

        await Future.delayed(
          const Duration(
            milliseconds: 5,
          ),
        );
      }

      await _loadUploadedFiles();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$uploadedCount file(s) '
                'uploaded successfully!',
          ),
        ),
      );
    } on StorageException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Storage error: ${e.message}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Upload failed: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  // =====================================================
  // CONTENT TYPE
  // =====================================================

  String _getContentType(String fileName) {
    final extension =
    fileName.split('.').last.toLowerCase();

    switch (extension) {
      case 'pdf':
        return 'application/pdf';

      case 'doc':
        return 'application/msword';

      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

      case 'txt':
        return 'text/plain';

      case 'ppt':
        return 'application/vnd.ms-powerpoint';

      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';

      case 'xls':
        return 'application/vnd.ms-excel';

      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';

      case 'png':
        return 'image/png';

      case 'gif':
        return 'image/gif';

      default:
        return 'application/octet-stream';
    }
  }

  // =====================================================
  // OPEN PDF
  // =====================================================

  Future<void> _openDocument(
      String fileName,
      ) async {
    final extension =
    fileName.split('.').last.toLowerCase();

    if (extension != 'pdf') {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'In-app viewing is currently '
                'available for PDF files only.',
          ),
        ),
      );

      return;
    }

    try {
      final filePath =
          '$_storageFolder/$fileName';

      final signedUrl = await _supabase
          .storage
          .from('study-materials')
          .createSignedUrl(
        filePath,
        3600,
      );

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfViewerScreen(
            pdfUrl: signedUrl,
            fileName: fileName,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open document: $e',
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
    final PdfDocument document = PdfDocument(
      inputBytes: bytes,
    );

    final String text =
    PdfTextExtractor(document).extractText();

    document.dispose();

    return text;
  }

  // =====================================================
  // EXTRACT UPLOADED PDF
  // =====================================================

  Future<void> _extractUploadedPdfText(
      String fileName,
      ) async {
    final extension =
    fileName.split('.').last.toLowerCase();

    if (extension != 'pdf') {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Text extraction is currently '
                'available for PDF files only.',
          ),
        ),
      );

      return;
    }

    try {
      setState(() {
        _isExtracting = true;
      });

      final filePath =
          '$_storageFolder/$fileName';

      final Uint8List pdfBytes =
      await _supabase
          .storage
          .from('study-materials')
          .download(filePath);

      final extractedText =
      await _extractPdfText(pdfBytes);

      if (!mounted) return;

      setState(() {
        _isExtracting = false;
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ExtractedTextScreen(
                fileName: fileName,
                extractedText: extractedText,
              ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isExtracting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not extract PDF text: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // GEMINI AI
  // =====================================================

  Future<String> _askGemini(
      String prompt,
      ) async {
    if (geminiApiKey.isEmpty) {
      throw Exception(
        'Gemini API key is not configured.\n\n'
            'Run the app using:\n'
            'flutter run --dart-define=GEMINI_API_KEY=YOUR_API_KEY',
      );
    }

    final model = GenerativeModel(
      model: 'gemini-3.6-flash',
      apiKey: geminiApiKey,
    );

    final response = await model.generateContent(
      [
        Content.text(prompt),
      ],
    );

    return response.text ??
        'No response was generated.';
  }

  // =====================================================
  // AI SUMMARY
  // =====================================================

  Future<void> _generateSummary(
      String fileName,
      ) async {
    try {
      setState(() {
        _isGeneratingAi = true;
      });

      final filePath =
          '$_storageFolder/$fileName';

      final Uint8List pdfBytes =
      await _supabase
          .storage
          .from('study-materials')
          .download(filePath);

      final text =
      await _extractPdfText(pdfBytes);

      if (text.trim().isEmpty) {
        throw Exception(
          'No readable text was found in the PDF.',
        );
      }

      final limitedText =
      text.length > 30000
          ? text.substring(0, 30000)
          : text;

      final result = await _askGemini(
        '''
You are an AI study assistant.

Subject: ${widget.subjectName}
Document: $fileName

Summarize the following study material.

Requirements:
1. Give a short overview.
2. List the most important concepts.
3. Explain important points simply.
4. Include important definitions or formulas.
5. Finish with key points to remember.

Study material:
$limitedText
''',
      );

      if (!mounted) return;

      setState(() {
        _isGeneratingAi = false;
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AiResultScreen(
            title: 'AI Summary',
            result: result,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isGeneratingAi = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'AI summary failed: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // AI QUIZ
  // =====================================================

  Future<void> _generateQuiz(
      String fileName,
      ) async {
    try {
      setState(() {
        _isGeneratingAi = true;
      });

      final filePath =
          '$_storageFolder/$fileName';

      final Uint8List pdfBytes =
      await _supabase
          .storage
          .from('study-materials')
          .download(filePath);

      final text =
      await _extractPdfText(pdfBytes);

      if (text.trim().isEmpty) {
        throw Exception(
          'No readable text was found in the PDF.',
        );
      }

      final limitedText =
      text.length > 30000
          ? text.substring(0, 30000)
          : text;

      final result = await _askGemini(
        '''
You are an AI study assistant.

Subject: ${widget.subjectName}
Document: $fileName

Create a study quiz from the material below.

Create:
- 10 multiple-choice questions.
- 4 options for every question.
- Clearly identify the correct answer.
- Give a short explanation for each answer.

Make the questions useful for a student preparing for an exam.

Study material:
$limitedText
''',
      );

      if (!mounted) return;

      setState(() {
        _isGeneratingAi = false;
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AiResultScreen(
            title: 'AI Quiz',
            result: result,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isGeneratingAi = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'AI quiz failed: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // DELETE DOCUMENT
  // =====================================================

  Future<void> _deleteDocument(
      int index,
      ) async {
    final fileName = uploadedFiles[index];

    final shouldDelete =
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Delete Document',
          ),
          content: Text(
            'Do you want to permanently '
                'delete "$fileName"?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text(
                'Cancel',
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text(
                'Delete',
              ),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) {
      return;
    }

    try {
      final filePath =
          '$_storageFolder/$fileName';

      await _supabase
          .storage
          .from('study-materials')
          .remove([
        filePath,
      ]);

      if (!mounted) return;

      setState(() {
        uploadedFiles.removeAt(index);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Document deleted successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Delete failed: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // BUILD DETAILS SCREEN
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.subjectName,
        ),
      ),
      floatingActionButton:
      FloatingActionButton.extended(
        onPressed:
        (_isUploading ||
            _isExtracting ||
            _isGeneratingAi)
            ? null
            : _uploadDocument,
        icon: _isUploading
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
          ),
        )
            : const Icon(
          Icons.upload_file_outlined,
        ),
        label: Text(
          _isUploading
              ? 'Uploading...'
              : 'Upload',
        ),
      ),
      body: _isLoadingFiles
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : uploadedFiles.isEmpty
          ? _buildEmptyDocuments()
          : _buildDocumentsList(),
    );
  }

  // =====================================================
  // EMPTY DOCUMENTS
  // =====================================================

  Widget _buildEmptyDocuments() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.folder_open_outlined,
              size: 80,
            ),
            const SizedBox(
              height: 20,
            ),
            const Text(
              'No documents uploaded',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(
              height: 10,
            ),
            Text(
              'Upload your '
                  '${widget.subjectName} '
                  'study materials here.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(
              height: 25,
            ),
            ElevatedButton.icon(
              onPressed:
              (_isUploading ||
                  _isGeneratingAi)
                  ? null
                  : _uploadDocument,
              icon: const Icon(
                Icons.upload_file_outlined,
              ),
              label: const Text(
                'Upload Document',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // DOCUMENT LIST
  // =====================================================

  Widget _buildDocumentsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: uploadedFiles.length,
      itemBuilder: (context, index) {
        final fileName =
        uploadedFiles[index];

        final extension =
        fileName.split('.').last.toLowerCase();

        final isPdf = extension == 'pdf';

        return Card(
          margin: const EdgeInsets.only(
            bottom: 12,
          ),
          child: ListTile(
            leading: CircleAvatar(
              child: Icon(
                isPdf
                    ? Icons.picture_as_pdf
                    : Icons.insert_drive_file_outlined,
              ),
            ),
            title: Text(
              fileName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              isPdf
                  ? 'Tap to open PDF'
                  : 'PDF viewing only',
            ),
            onTap:
            (_isUploading ||
                _isExtracting ||
                _isGeneratingAi)
                ? null
                : () {
              _openDocument(fileName);
            },
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // AI SUMMARY
                if (isPdf)
                  IconButton(
                    tooltip: 'AI Summary',
                    icon: const Icon(
                      Icons.summarize_outlined,
                    ),
                    onPressed:
                    (_isUploading ||
                        _isExtracting ||
                        _isGeneratingAi)
                        ? null
                        : () {
                      _generateSummary(
                        fileName,
                      );
                    },
                  ),

                // AI QUIZ
                if (isPdf)
                  IconButton(
                    tooltip: 'Generate Quiz',
                    icon: const Icon(
                      Icons.quiz_outlined,
                    ),
                    onPressed:
                    (_isUploading ||
                        _isExtracting ||
                        _isGeneratingAi)
                        ? null
                        : () {
                      _generateQuiz(
                        fileName,
                      );
                    },
                  ),

                // EXTRACT TEXT
                if (isPdf)
                  IconButton(
                    tooltip: 'Extract text',
                    icon: const Icon(
                      Icons.text_snippet_outlined,
                    ),
                    onPressed:
                    (_isUploading ||
                        _isExtracting ||
                        _isGeneratingAi)
                        ? null
                        : () {
                      _extractUploadedPdfText(
                        fileName,
                      );
                    },
                  ),

                // DELETE
                IconButton(
                  tooltip: 'Delete document',
                  icon: const Icon(
                    Icons.delete_outline,
                  ),
                  onPressed:
                  (_isUploading ||
                      _isExtracting ||
                      _isGeneratingAi)
                      ? null
                      : () {
                    _deleteDocument(index);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}