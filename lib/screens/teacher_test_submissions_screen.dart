import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'teacher_submission_review_screen.dart';

class TeacherTestSubmissionsScreen extends StatelessWidget {
  final String testId;
  final String testTitle;

  const TeacherTestSubmissionsScreen({
    super.key,
    required this.testId,
    required this.testTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Submissions'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('tests')
            .doc(testId)
            .collection('submissions')
            .orderBy('submittedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final submissions = snapshot.data!.docs;
          if (submissions.isEmpty) {
            return Center(
              child: Text('No submissions yet for $testTitle.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: submissions.length,
            itemBuilder: (context, index) {
              final submissionDoc = submissions[index];
              final submission = submissionDoc.data() as Map<String, dynamic>;
              final studentId =
                  submission['studentId']?.toString() ?? submissionDoc.id;
              final score = (submission['score'] as num?)?.toInt() ?? 0;
              final totalMarks = (submission['totalMarks'] as num?)?.toInt() ?? 0;
              final correctCount =
                  (submission['correctCount'] as num?)?.toInt() ?? 0;
              final questionCount =
                  (submission['questionCount'] as num?)?.toInt() ?? 0;
              final submittedAt =
                  (submission['submittedAt'] as Timestamp?)?.toDate();

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .doc(studentId)
                    .get(),
                builder: (context, userSnapshot) {
                  final userData =
                      userSnapshot.data?.data() as Map<String, dynamic>? ?? {};
                  final studentName = userData['name']?.toString().trim();
                  final displayName = (studentName?.isNotEmpty ?? false)
                      ? studentName!
                      : 'Student';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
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
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      title: Text(
                        displayName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Score: $score / $totalMarks'),
                            const SizedBox(height: 4),
                            Text('Correct: $correctCount / $questionCount'),
                            if (submittedAt != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Submitted on ${submittedAt.day}/${submittedAt.month}/${submittedAt.year}',
                              ),
                            ],
                          ],
                        ),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TeacherSubmissionReviewScreen(
                              testId: testId,
                              studentId: studentId,
                              studentName: displayName,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
