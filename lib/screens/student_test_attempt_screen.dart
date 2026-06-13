import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/exam_lock_service.dart';
import '../utils/test_visibility.dart';

class StudentTestAttemptScreen extends StatefulWidget {
  final String testId;
  final Map<String, dynamic> data;

  const StudentTestAttemptScreen({
    super.key,
    required this.testId,
    required this.data,
  });

  @override
  State<StudentTestAttemptScreen> createState() => _StudentTestAttemptScreenState();
}

class _StudentTestAttemptScreenState extends State<StudentTestAttemptScreen>
    with WidgetsBindingObserver {
  final ExamLockService _examLockService = ExamLockService();

  late List<int?> _selectedAnswers;
  Timer? _countdownTimer;
  Timer? _antiCheatTimer;
  bool _submitting = false;
  bool _testStarted = false;
  bool _autoSubmitted = false;
  int _currentQuestionIndex = 0;
  int _secondsRemaining = 0;
  int _violations = 0;

  List<Map<String, dynamic>> get _questions =>
      (widget.data['questions'] as List<dynamic>? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedAnswers = List<int?>.filled(_questions.length, null);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _antiCheatTimer?.cancel();
    _examLockService.disableExamMode();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_testStarted || _submitting || _autoSubmitted) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _forceSubmitForViolation('app_left_focus');
    }
  }

  Future<void> _startTest() async {
    final durationMinutes = (widget.data['durationMinutes'] as num?)?.toInt() ?? 0;

    setState(() {
      _testStarted = true;
      _secondsRemaining = durationMinutes * 60;
    });

    await _examLockService.enableExamMode();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _submitting) {
        timer.cancel();
        return;
      }

      if (_secondsRemaining <= 1) {
        timer.cancel();
        _submitAttempt(autoSubmitted: true, reason: 'time_expired');
        return;
      }

      setState(() {
        _secondsRemaining -= 1;
      });
    });

    _antiCheatTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted || !_testStarted || _submitting || _autoSubmitted) {
        timer.cancel();
        return;
      }

      final isInMultiWindow = await _examLockService.isInMultiWindowMode();
      if (isInMultiWindow) {
        _forceSubmitForViolation('split_screen_detected');
      }
    });
  }

  Future<void> _forceSubmitForViolation(String reason) async {
    if (_submitting || _autoSubmitted) return;

    _violations += 1;
    _autoSubmitted = true;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anti-cheat rule triggered. Your test is being submitted.'),
        ),
      );
    }

    await _submitAttempt(autoSubmitted: true, reason: reason);
  }

  Future<void> _submitAttempt({
    bool autoSubmitted = false,
    String reason = 'manual_submit',
  }) async {
    if (_submitting) return;

    if (!autoSubmitted && _selectedAnswers.any((answer) => answer == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Answer every question before submitting.')),
      );
      return;
    }

    setState(() => _submitting = true);
    _countdownTimer?.cancel();
    _antiCheatTimer?.cancel();

    try {
      final user = FirebaseAuth.instance.currentUser!;
      final answers = _selectedAnswers.map((answer) => answer ?? -1).toList();

      int score = 0;
      int correctCount = 0;

      for (int i = 0; i < _questions.length; i++) {
        final question = _questions[i];
        final correctOption = (question['correctOption'] as num?)?.toInt() ?? -1;
        final marks = (question['marks'] as num?)?.toInt() ?? 0;
        if (answers[i] == correctOption) {
          score += marks;
          correctCount++;
        }
      }

      await FirebaseFirestore.instance
          .collection('tests')
          .doc(widget.testId)
          .collection('submissions')
          .doc(user.uid)
          .set({
        'studentId': user.uid,
        'answers': answers,
        'score': score,
        'correctCount': correctCount,
        'questionCount': _questions.length,
        'totalMarks': widget.data['totalMarks'] ?? 0,
        'submittedAt': Timestamp.now(),
        'attemptStarted': _testStarted,
        'autoSubmitted': autoSubmitted,
        'submissionReason': reason,
        'violations': _violations,
      });

      await _examLockService.disableExamMode();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            autoSubmitted
                ? 'Test submitted automatically.'
                : 'Test submitted successfully.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _goToNextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() => _currentQuestionIndex += 1);
    }
  }

  void _goToPreviousQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() => _currentQuestionIndex -= 1);
    }
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;
    final scheduledAt = (widget.data['scheduledAt'] as Timestamp?)?.toDate();
    final durationMinutes = (widget.data['durationMinutes'] as num?)?.toInt() ?? 0;
    final endTime = scheduledAt?.add(Duration(minutes: durationMinutes));
    final now = DateTime.now();
    final notStarted = scheduledAt != null && now.isBefore(scheduledAt);
    final isClosed = endTime != null && now.isAfter(endTime);
    final isExpiredForFeed = !shouldShowTestToStudent(widget.data, now: now);

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tests')
          .doc(widget.testId)
          .collection('submissions')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        final hasSubmitted = snapshot.data?.exists ?? false;
        final submission =
            snapshot.data?.data() as Map<String, dynamic>? ?? <String, dynamic>{};

        return PopScope(
          canPop: hasSubmitted || !_testStarted || _submitting,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop || hasSubmitted || !_testStarted || _submitting) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Back navigation is disabled during the test.'),
              ),
            );
          },
          child: Scaffold(
            backgroundColor: const Color(0xFFF5F7FB),
            appBar: AppBar(
              automaticallyImplyLeading: hasSubmitted || !_testStarted,
              title: Text(widget.data['title']?.toString() ?? 'Test'),
              actions: _testStarted && !hasSubmitted
                  ? [
                      Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _formatTime(_secondsRemaining),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ]
                  : null,
            ),
            body: Builder(
              builder: (context) {

                if (hasSubmitted) {
                  return _submittedView(submission);
                }

                if (notStarted) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'This test is not open yet. It starts at ${scheduledAt!.day}/${scheduledAt.month}/${scheduledAt.year}.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (isExpiredForFeed && !_testStarted) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'This test is no longer available in your feed because it is older than 3 days.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (isClosed && !_testStarted) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'This test has closed. You can no longer submit an attempt.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (!_testStarted) {
                  return _preTestOverview();
                }

                return _questionByQuestionView();
              },
            ),
          ),
        );
      },
    );
  }

  Widget _preTestOverview() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Test Overview',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text(
                widget.data['instructions']?.toString().trim().isNotEmpty == true
                    ? widget.data['instructions'].toString()
                    : 'Read each question carefully and choose the best answer.',
              ),
              const SizedBox(height: 16),
              Text('Questions: ${_questions.length}'),
              const SizedBox(height: 8),
              Text('Marks per question: ${widget.data['marksPerQuestion'] ?? 0}'),
              const SizedBox(height: 8),
              Text('Total marks: ${widget.data['totalMarks'] ?? 0}'),
              const SizedBox(height: 8),
              Text('Time limit: ${widget.data['durationMinutes'] ?? 0} minutes'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _card(
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Exam Rules',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 12),
              Text('1. You must stay inside the app while attempting the test.'),
              SizedBox(height: 8),
              Text('2. Split screen and multi-window mode are not allowed.'),
              SizedBox(height: 8),
              Text('3. Back navigation is disabled once the test begins.'),
              SizedBox(height: 8),
              Text('4. If the app loses focus, your test may be auto-submitted.'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _submitting ? null : _startTest,
            child: const Text('Begin Test'),
          ),
        ),
      ],
    );
  }

  Widget _questionByQuestionView() {
    final question = _questions[_currentQuestionIndex];
    final options = (question['options'] as List<dynamic>? ?? [])
        .map((item) => item.toString())
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text('${question['marks'] ?? 0} marks'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                question['question']?.toString() ?? '',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              ...options.asMap().entries.map((optionEntry) {
                final optionIndex = optionEntry.key;
                final optionText = optionEntry.value;

                return RadioListTile<int>(
                  value: optionIndex,
                  groupValue: _selectedAnswers[_currentQuestionIndex],
                  onChanged: (value) {
                    setState(() {
                      _selectedAnswers[_currentQuestionIndex] = value;
                    });
                  },
                  title: Text('${_optionLabel(optionIndex)}. $optionText'),
                  contentPadding: EdgeInsets.zero,
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _currentQuestionIndex == 0 ? null : _goToPreviousQuestion,
                child: const Text('Previous'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _currentQuestionIndex == _questions.length - 1
                    ? () => _submitAttempt()
                    : _goToNextQuestion,
                child: Text(
                  _currentQuestionIndex == _questions.length - 1
                      ? 'Submit Test'
                      : 'Next',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _submittedView(Map<String, dynamic> submission) {
    final score = (submission['score'] as num?)?.toInt() ?? 0;
    final totalMarks = (submission['totalMarks'] as num?)?.toInt() ?? 0;
    final correctCount = (submission['correctCount'] as num?)?.toInt() ?? 0;
    final questionCount =
        (submission['questionCount'] as num?)?.toInt() ?? _questions.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Submission complete',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Text('Score: $score / $totalMarks'),
              const SizedBox(height: 6),
              Text('Correct answers: $correctCount / $questionCount'),
              if ((submission['autoSubmitted'] as bool?) ?? false) ...[
                const SizedBox(height: 6),
                const Text('This test was auto-submitted by the anti-cheat system.'),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Back To Tests'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ..._questions.asMap().entries.map((entry) {
          final index = entry.key;
          final question = entry.value;
          final options = (question['options'] as List<dynamic>? ?? [])
              .map((item) => item.toString())
              .toList();
          final savedAnswers = submission['answers'] as List<dynamic>? ?? <dynamic>[];
          final selected = index < savedAnswers.length ? savedAnswers[index] : null;
          final selectedIndex = (selected as num?)?.toInt() ?? -1;
          final correctIndex = (question['correctOption'] as num?)?.toInt() ?? -1;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Question ${index + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(question['question']?.toString() ?? ''),
                  const SizedBox(height: 12),
                  ...options.asMap().entries.map((optionEntry) {
                    final optionIndex = optionEntry.key;
                    final optionText = optionEntry.value;
                    final isSelected = optionIndex == selectedIndex;
                    final isCorrect = optionIndex == correctIndex;
                    final backgroundColor = isCorrect
                        ? Colors.green.withOpacity(0.10)
                        : isSelected
                            ? Colors.orange.withOpacity(0.10)
                            : const Color(0xFFF7F8FB);

                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isCorrect
                              ? Colors.green.shade300
                              : isSelected
                                  ? Colors.orange.shade300
                                  : Colors.grey.shade300,
                        ),
                      ),
                      child: Text('${_optionLabel(optionIndex)}. $optionText'),
                    );
                  }),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  String _optionLabel(int index) => String.fromCharCode(65 + index);

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            blurRadius: 10,
            color: Colors.black.withOpacity(0.05),
          ),
        ],
      ),
      child: child,
    );
  }
}
