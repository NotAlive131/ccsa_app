import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'teacher_test_submissions_screen.dart';

class TestDetailScreen extends StatelessWidget {
  final String testId;

  const TestDetailScreen({
    super.key,
    required this.testId,
  });

  Future<void> _updateStatus(String status) {
    return FirebaseFirestore.instance.collection('tests').doc(testId).update({
      'status': status,
      'publishedAt': status == 'published' ? Timestamp.now() : null,
    });
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: const Text('Test Details')),
      floatingActionButton: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
        builder: (context, snapshot) {
          final userData = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final isTeacher = userData['role'] == 'teacher';
          if (!isTeacher) return const SizedBox.shrink();

          return FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TeacherTestSubmissionsScreen(
                    testId: testId,
                    testTitle: 'Test',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.assignment_turned_in),
            label: const Text('View Submissions'),
          );
        },
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('tests').doc(testId).snapshots(),
        builder: (context, testSnapshot) {
          if (!testSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = testSnapshot.data!.data() as Map<String, dynamic>? ?? {};
          final questions = (data['questions'] as List<dynamic>? ?? [])
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
          final scheduledAt = (data['scheduledAt'] as Timestamp?)?.toDate();
          final status = data['status']?.toString() ?? 'draft';

          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
            builder: (context, userSnapshot) {
              if (!userSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final userData =
                  userSnapshot.data!.data() as Map<String, dynamic>? ?? {};
              final role = userData['role']?.toString() ?? '';
              final isTeacher = role == 'teacher';

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['title']?.toString() ?? 'Untitled Test',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _chip(data['subjectName']?.toString() ?? 'Subject'),
                            _chip(data['semesterId']?.toString() ?? 'Semester'),
                            _chip(data['type']?.toString() ?? 'test'),
                            _chip(data['format']?.toString() ?? 'mcq'),
                            _chip(status),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if ((data['topic']?.toString().trim().isNotEmpty ?? false))
                          Text(
                            'Topic: ${data['topic']}',
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                        if (scheduledAt != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            "Scheduled: ${DateFormat('dd MMM yyyy, hh:mm a').format(scheduledAt)}",
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          'Duration: ${data['durationMinutes'] ?? 0} minutes',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Total marks: ${data['totalMarks'] ?? 0}',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                        if ((data['instructions']?.toString().trim().isNotEmpty ??
                            false)) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Instructions',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(data['instructions'].toString()),
                        ],
                        if (isTeacher) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: status == 'published'
                                      ? null
                                      : () => _updateStatus('published'),
                                  icon: const Icon(Icons.publish),
                                  label: const Text('Publish Test'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: status == 'draft'
                                      ? null
                                      : () => _updateStatus('draft'),
                                  icon: const Icon(Icons.unpublished),
                                  label: const Text('Move To Draft'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isTeacher ? 'MCQs And Answer Key' : 'MCQ Questions',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (questions.isEmpty)
                    _card(
                      child: const Text('No questions were saved for this test.'),
                    ),
                  ...questions.asMap().entries.map((entry) {
                    final index = entry.key;
                    final question = entry.value;
                    final options = (question['options'] as List<dynamic>? ?? [])
                        .map((item) => item.toString())
                        .toList();
                    final correctOption =
                        (question['correctOption'] as num?)?.toInt() ?? -1;
                    final explanation =
                        question['explanation']?.toString() ?? '';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Question ${index + 1}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text('${question['marks'] ?? 0} marks'),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(question['question']?.toString() ?? ''),
                            const SizedBox(height: 12),
                            ...options.asMap().entries.map((optionEntry) {
                              final optionIndex = optionEntry.key;
                              final optionText = optionEntry.value;
                              final isCorrect =
                                  isTeacher && optionIndex == correctOption;

                              return Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isCorrect
                                      ? Colors.green.withOpacity(0.08)
                                      : const Color(0xFFF7F8FB),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isCorrect
                                        ? Colors.green.shade300
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Text(
                                  '${_optionLabel(optionIndex)}. $optionText',
                                ),
                              );
                            }),
                            if (isTeacher &&
                                correctOption >= 0 &&
                                options.length > correctOption)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'Correct answer: ${_optionLabel(correctOption)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            if (isTeacher && explanation.trim().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text('Explanation: $explanation'),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          );
        },
      ),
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

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4FA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label),
    );
  }
}
