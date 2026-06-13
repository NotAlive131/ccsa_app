import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/gemini_service.dart';

class CreateTestScreen extends StatefulWidget {
  const CreateTestScreen({super.key});

  @override
  State<CreateTestScreen> createState() => _CreateTestScreenState();
}

class _CreateTestScreenState extends State<CreateTestScreen> {
  final _titleController = TextEditingController();
  final _topicController = TextEditingController();
  final _instructionsController = TextEditingController();
  final GeminiService _geminiService = GeminiService();

  String? _selectedSubjectId;
  String? _selectedSubjectName;
  String? _selectedSemesterId;
  String _status = 'draft';
  int _questionCount = 5;
  int _marksPerQuestion = 1;
  int _durationMinutes = 30;
  DateTime? _scheduledAt;
  bool _saving = false;
  bool _generating = false;
  List<_EditableQuestion> _questions = <_EditableQuestion>[];

  @override
  void dispose() {
    _titleController.dispose();
    _topicController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _pickSchedule() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2100),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _scheduledAt == null
          ? TimeOfDay.now()
          : TimeOfDay.fromDateTime(_scheduledAt!),
    );

    if (time == null) return;

    setState(() {
      _scheduledAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _addQuestion() {
    setState(() {
      _questions = [
        ..._questions,
        _EditableQuestion.empty(defaultMarks: _marksPerQuestion),
      ];
    });
  }

  Future<void> _generateQuestions() async {
    if (_selectedSubjectName == null || _selectedSemesterId == null) {
      _showMessage('Select a subject before using AI generation.');
      return;
    }

    setState(() => _generating = true);

    try {
      final data = await _geminiService.generateTestQuestions(
        subjectName: _selectedSubjectName!,
        semesterId: _selectedSemesterId!,
        topic: _topicController.text.trim(),
        testType: 'class',
        questionCount: _questionCount,
        marksPerQuestion: _marksPerQuestion,
        instructions: _instructionsController.text.trim(),
      );

      final generatedQuestions = (data['questions'] as List<dynamic>? ?? [])
          .map(
            (item) => _EditableQuestion.fromMap(
              Map<String, dynamic>.from(item as Map),
              defaultMarks: _marksPerQuestion,
            ),
          )
          .where((item) => item.isValidMcq)
          .toList();

      if (generatedQuestions.isEmpty) {
        _showMessage('AI did not return valid MCQ questions.');
        return;
      }

      setState(() {
        if (_titleController.text.trim().isEmpty &&
            (data['title']?.toString().trim().isNotEmpty ?? false)) {
          _titleController.text = data['title'].toString().trim();
        }
        if (_instructionsController.text.trim().isEmpty &&
            (data['instructions']?.toString().trim().isNotEmpty ?? false)) {
          _instructionsController.text = data['instructions'].toString().trim();
        }
        _questions = generatedQuestions;
      });

      _showMessage('AI MCQ questions generated. Review them before saving.');
    } on GeminiServiceException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Failed to generate questions.');
    } finally {
      if (mounted) {
        setState(() => _generating = false);
      }
    }
  }

  Future<void> _saveTest() async {
    if (_selectedSubjectId == null ||
        _selectedSubjectName == null ||
        _selectedSemesterId == null ||
        _titleController.text.trim().isEmpty ||
        _scheduledAt == null) {
      _showMessage('Fill in the title, subject, and schedule first.');
      return;
    }

    final cleanedQuestions = _questions
        .map((q) => q.trimmed())
        .where((q) => q.isValidMcq)
        .toList();

    if (cleanedQuestions.isEmpty) {
      _showMessage('Add at least one valid MCQ with 4 options and a correct answer.');
      return;
    }

    setState(() => _saving = true);

    try {
      final teacherId = FirebaseAuth.instance.currentUser!.uid;
      final totalMarks = cleanedQuestions.fold<int>(
        0,
        (sum, question) => sum + question.marks,
      );

      await FirebaseFirestore.instance.collection('tests').add({
        'title': _titleController.text.trim(),
        'topic': _topicController.text.trim(),
        'instructions': _instructionsController.text.trim(),
        'format': 'mcq',
        'subjectId': _selectedSubjectId,
        'subjectName': _selectedSubjectName,
        'semesterId': _selectedSemesterId,
        'teacherId': teacherId,
        'type': 'class',
        'status': _status,
        'durationMinutes': _durationMinutes,
        'marksPerQuestion': _marksPerQuestion,
        'questionCount': cleanedQuestions.length,
        'totalMarks': totalMarks,
        'scheduledAt': Timestamp.fromDate(_scheduledAt!),
        'createdAt': Timestamp.now(),
        'questions': cleanedQuestions.map((q) => q.toMap()).toList(),
      });

      if (!mounted) return;
      Navigator.pop(context);
    } catch (_) {
      _showMessage('Failed to save the test.');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _updateQuestion(int index, _EditableQuestion updated) {
    setState(() {
      _questions[index] = updated;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teacherId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: const Text('Create Test')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('subjects')
            .where('teacherIds', arrayContains: teacherId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final subjectDocs = snapshot.data!.docs;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionCard(
                  child: Column(
                    children: [
                      TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Test title',
                          border: InputBorder.none,
                        ),
                      ),
                      const Divider(),
                      TextField(
                        controller: _topicController,
                        decoration: const InputDecoration(
                          labelText: 'Topic or unit',
                          hintText: 'Example: Data Structures Unit 2',
                          border: InputBorder.none,
                        ),
                      ),
                      const Divider(),
                      TextField(
                        controller: _instructionsController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Instructions',
                          hintText: 'Example: Choose the best option.',
                          border: InputBorder.none,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: _selectedSubjectId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Subject',
                          border: InputBorder.none,
                        ),
                        items: subjectDocs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final subjectLabel =
                              '${data['name']} (${data['semesterId']})';
                          return DropdownMenuItem<String>(
                            value: doc.id,
                            child: Text(
                              subjectLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          final selected =
                              subjectDocs.firstWhere((doc) => doc.id == value);
                          final data = selected.data() as Map<String, dynamic>;
                          setState(() {
                            _selectedSubjectId = selected.id;
                            _selectedSubjectName = data['name']?.toString();
                            _selectedSemesterId = data['semesterId']?.toString();
                          });
                        },
                      ),
                      const Divider(),
                      DropdownButtonFormField<String>(
                        value: _status,
                        decoration: const InputDecoration(
                          labelText: 'Visibility',
                          border: InputBorder.none,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'draft', child: Text('Draft')),
                          DropdownMenuItem(
                            value: 'published',
                            child: Text('Published'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _status = value);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.schedule),
                        title: Text(
                          _scheduledAt == null
                              ? 'Set date and time'
                              : DateFormat('dd MMM yyyy, hh:mm a').format(_scheduledAt!),
                        ),
                        onTap: _pickSchedule,
                      ),
                      const Divider(),
                      _numberStepper(
                        label: 'Questions',
                        value: _questionCount,
                        min: 1,
                        max: 20,
                        onChanged: (value) => setState(() => _questionCount = value),
                      ),
                      _numberStepper(
                        label: 'Marks per question',
                        value: _marksPerQuestion,
                        min: 1,
                        max: 10,
                        onChanged: (value) => setState(() => _marksPerQuestion = value),
                      ),
                      _numberStepper(
                        label: 'Duration (minutes)',
                        value: _durationMinutes,
                        min: 15,
                        max: 180,
                        step: 15,
                        onChanged: (value) =>
                            setState(() => _durationMinutes = value),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _generating ? null : _generateQuestions,
                        icon: _generating
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(
                          _generating ? 'Generating...' : 'Generate MCQs With AI',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _saveTest,
                        icon: _saving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save),
                        label: Text(_saving ? 'Saving...' : 'Save Test'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'MCQ Questions',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    TextButton.icon(
                      onPressed: _addQuestion,
                      icon: const Icon(Icons.add),
                      label: const Text('Add MCQ'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_questions.isEmpty)
                  _sectionCard(
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No MCQs yet. Add them manually or generate them with AI.',
                      ),
                    ),
                  ),
                ...List.generate(_questions.length, (index) {
                  final question = _questions[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _sectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Question ${index + 1}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _questions = [..._questions]..removeAt(index);
                                  });
                                },
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                          TextFormField(
                            initialValue: question.question,
                            minLines: 2,
                            maxLines: 4,
                            decoration: const InputDecoration(labelText: 'Question'),
                            onChanged: (value) {
                              _updateQuestion(
                                index,
                                question.copyWith(question: value),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          ...List.generate(4, (optionIndex) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: TextFormField(
                                initialValue: question.options[optionIndex],
                                decoration: InputDecoration(
                                  labelText: 'Option ${_optionLabel(optionIndex)}',
                                ),
                                onChanged: (value) {
                                  final updatedOptions = [...question.options];
                                  updatedOptions[optionIndex] = value;
                                  _updateQuestion(
                                    index,
                                    question.copyWith(options: updatedOptions),
                                  );
                                },
                              ),
                            );
                          }),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<int>(
                            value: question.correctOption,
                            decoration: const InputDecoration(
                              labelText: 'Correct option',
                            ),
                            items: List.generate(
                              4,
                              (optionIndex) => DropdownMenuItem<int>(
                                value: optionIndex,
                                child: Text('Option ${_optionLabel(optionIndex)}'),
                              ),
                            ),
                            onChanged: (value) {
                              if (value == null) return;
                              _updateQuestion(
                                index,
                                question.copyWith(correctOption: value),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            initialValue: question.explanation,
                            minLines: 2,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              labelText: 'Teacher explanation',
                            ),
                            onChanged: (value) {
                              _updateQuestion(
                                index,
                                question.copyWith(explanation: value),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          _numberStepper(
                            label: 'Marks',
                            value: question.marks,
                            min: 1,
                            max: 20,
                            onChanged: (value) {
                              _updateQuestion(index, question.copyWith(marks: value));
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  String _optionLabel(int index) => String.fromCharCode(65 + index);

  Widget _numberStepper({
    required String label,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
    int step = 1,
  }) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          onPressed: value > min ? () => onChanged(value - step) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text('$value', style: const TextStyle(fontWeight: FontWeight.w600)),
        IconButton(
          onPressed: value < max ? () => onChanged(value + step) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            color: Colors.black.withOpacity(0.05),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _EditableQuestion {
  final String question;
  final List<String> options;
  final int correctOption;
  final String explanation;
  final int marks;

  const _EditableQuestion({
    required this.question,
    required this.options,
    required this.correctOption,
    required this.explanation,
    required this.marks,
  });

  factory _EditableQuestion.empty({required int defaultMarks}) {
    return _EditableQuestion(
      question: '',
      options: List<String>.filled(4, ''),
      correctOption: 0,
      explanation: '',
      marks: defaultMarks,
    );
  }

  factory _EditableQuestion.fromMap(
    Map<String, dynamic> map, {
    required int defaultMarks,
  }) {
    final rawOptions = (map['options'] as List<dynamic>? ?? <dynamic>[])
        .map((option) => option.toString())
        .toList();
    while (rawOptions.length < 4) {
      rawOptions.add('');
    }

    return _EditableQuestion(
      question: map['question']?.toString() ?? '',
      options: rawOptions.take(4).toList(),
      correctOption:
          (((map['correctOption'] as num?)?.toInt() ?? 0).clamp(0, 3)) as int,
      explanation: map['explanation']?.toString() ?? '',
      marks: (map['marks'] as num?)?.toInt() ?? defaultMarks,
    );
  }

  bool get isValidMcq {
    return question.trim().isNotEmpty &&
        options.every((option) => option.trim().isNotEmpty) &&
        correctOption >= 0 &&
        correctOption < options.length;
  }

  _EditableQuestion copyWith({
    String? question,
    List<String>? options,
    int? correctOption,
    String? explanation,
    int? marks,
  }) {
    return _EditableQuestion(
      question: question ?? this.question,
      options: options ?? this.options,
      correctOption: correctOption ?? this.correctOption,
      explanation: explanation ?? this.explanation,
      marks: marks ?? this.marks,
    );
  }

  _EditableQuestion trimmed() {
    return _EditableQuestion(
      question: question.trim(),
      options: options.map((option) => option.trim()).toList(),
      correctOption: correctOption,
      explanation: explanation.trim(),
      marks: marks,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'question': question.trim(),
      'options': options.map((option) => option.trim()).toList(),
      'correctOption': correctOption,
      'correctAnswer': options[correctOption].trim(),
      'explanation': explanation.trim(),
      'marks': marks,
    };
  }
}
