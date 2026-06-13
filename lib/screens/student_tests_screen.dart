import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'student_test_leaderboard_screen.dart';
import 'student_test_attempt_screen.dart';
import '../utils/test_visibility.dart';

class StudentTestsScreen extends StatelessWidget {
  final String semesterId;

  const StudentTestsScreen({
    super.key,
    required this.semesterId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Tests'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('tests')
            .where('semesterId', isEqualTo: semesterId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return shouldShowTestToStudent(data);
          }).toList();
          docs.sort((a, b) {
            final aDate = (a['scheduledAt'] as Timestamp?)?.toDate();
            final bDate = (b['scheduledAt'] as Timestamp?)?.toDate();
            if (aDate == null || bDate == null) return 0;
            return aDate.compareTo(bDate);
          });

          if (docs.isEmpty) {
            return const Center(
              child: Text('No published tests for your semester yet.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final scheduledAt = (data['scheduledAt'] as Timestamp?)?.toDate();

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
                    data['title']?.toString() ?? 'Untitled Test',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${data['subjectName'] ?? 'Subject'} • ${data['type'] ?? 'test'}',
                        ),
                        const SizedBox(height: 4),
                        Text(_buildScheduleLabel(scheduledAt, data)),
                        const SizedBox(height: 4),
                        Text(
                          '${data['questionCount'] ?? 0} questions • ${data['totalMarks'] ?? 0} marks',
                        ),
                      ],
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StudentTestAttemptScreen(
                          testId: doc.id,
                          data: data,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => StudentTestLeaderboardScreen(
                semesterId: semesterId,
              ),
            ),
          );
        },
        icon: const Icon(Icons.leaderboard),
        label: const Text('Leaderboard'),
      ),
    );
  }

  String _buildScheduleLabel(
    DateTime? scheduledAt,
    Map<String, dynamic> data,
  ) {
    if (scheduledAt == null) return 'Schedule not set';

    final durationMinutes = (data['durationMinutes'] as num?)?.toInt() ?? 0;
    final endTime = scheduledAt.add(Duration(minutes: durationMinutes));
    final now = DateTime.now();

    if (now.isBefore(scheduledAt)) {
      return 'Upcoming on ${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}';
    }

    if (now.isBefore(endTime)) {
      return 'Ongoing now';
    }

    return 'Completed on ${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}';
  }
}
