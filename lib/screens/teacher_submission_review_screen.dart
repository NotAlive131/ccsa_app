import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class TeacherSubmissionReviewScreen extends StatelessWidget {
  final String testId;
  final String studentId;
  final String studentName;

  const TeacherSubmissionReviewScreen({
    super.key,
    required this.testId,
    required this.studentId,
    required this.studentName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: Text(studentName),
      ),
      body: FutureBuilder<List<DocumentSnapshot>>(
        future: Future.wait([
          FirebaseFirestore.instance.collection('tests').doc(testId).get(),
          FirebaseFirestore.instance
              .collection('tests')
              .doc(testId)
              .collection('submissions')
              .doc(studentId)
              .get(),
        ]),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final testData =
              snapshot.data![0].data() as Map<String, dynamic>? ?? {};
          final submissionData =
              snapshot.data![1].data() as Map<String, dynamic>? ?? {};
          final questions = (testData['questions'] as List<dynamic>? ?? [])
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
          final answers =
              (submissionData['answers'] as List<dynamic>? ?? <dynamic>[])
                  .map((item) => (item as num?)?.toInt())
                  .toList();
          final score = (submissionData['score'] as num?)?.toInt() ?? 0;
          final totalMarks = (submissionData['totalMarks'] as num?)?.toInt() ?? 0;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      testData['title']?.toString() ?? 'Test',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('Student: $studentName'),
                    const SizedBox(height: 6),
                    Text('Score: $score / $totalMarks'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...questions.asMap().entries.map((entry) {
                final index = entry.key;
                final question = entry.value;
                final options = (question['options'] as List<dynamic>? ?? [])
                    .map((item) => item.toString())
                    .toList();
                final selectedIndex = index < answers.length ? answers[index] : null;
                final correctIndex =
                    (question['correctOption'] as num?)?.toInt() ?? -1;
                final explanation = question['explanation']?.toString() ?? '';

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
                            child: Text(
                              '${_optionLabel(optionIndex)}. $optionText',
                            ),
                          );
                        }),
                        if (selectedIndex != null && selectedIndex >= 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Student selected: ${_optionLabel(selectedIndex)}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        if (correctIndex >= 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Correct answer: ${_optionLabel(correctIndex)}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        if (explanation.trim().isNotEmpty)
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
}
