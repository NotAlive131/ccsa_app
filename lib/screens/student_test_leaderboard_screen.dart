import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class StudentTestLeaderboardScreen extends StatelessWidget {
  final String semesterId;

  const StudentTestLeaderboardScreen({
    super.key,
    required this.semesterId,
  });

  Future<List<_LeaderboardEntry>> _loadLeaderboard() async {
    final testsSnapshot = await FirebaseFirestore.instance
        .collection('tests')
        .where('semesterId', isEqualTo: semesterId)
        .where('status', isEqualTo: 'published')
        .get();

    final tests = testsSnapshot.docs;
    if (tests.isEmpty) return <_LeaderboardEntry>[];

    final Map<String, _LeaderboardAccumulator> totals =
        <String, _LeaderboardAccumulator>{};

    for (final test in tests) {
      final testData = test.data();
      final totalMarks = (testData['totalMarks'] as num?)?.toInt() ?? 0;

      final submissionsSnapshot = await FirebaseFirestore.instance
          .collection('tests')
          .doc(test.id)
          .collection('submissions')
          .get();

      for (final submission in submissionsSnapshot.docs) {
        final submissionData = submission.data();
        final studentId =
            submissionData['studentId']?.toString() ?? submission.id;
        final score = (submissionData['score'] as num?)?.toInt() ?? 0;

        totals.update(
          studentId,
          (existing) => existing.copyWith(
            totalScore: existing.totalScore + score,
            totalMarks: existing.totalMarks + totalMarks,
            attemptedTests: existing.attemptedTests + 1,
          ),
          ifAbsent: () => _LeaderboardAccumulator(
            studentId: studentId,
            totalScore: score,
            totalMarks: totalMarks,
            attemptedTests: 1,
          ),
        );
      }
    }

    final entries = await Future.wait(
      totals.values.map((item) async {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(item.studentId)
            .get();
        final userData = userDoc.data() ?? <String, dynamic>{};
        final name = userData['name']?.toString().trim();

        return _LeaderboardEntry(
          studentId: item.studentId,
          studentName: (name?.isNotEmpty ?? false) ? name! : 'Student',
          totalScore: item.totalScore,
          totalMarks: item.totalMarks,
          attemptedTests: item.attemptedTests,
        );
      }),
    );

    entries.sort((a, b) {
      final aPercentage =
          a.totalMarks == 0 ? 0 : a.totalScore / a.totalMarks;
      final bPercentage =
          b.totalMarks == 0 ? 0 : b.totalScore / b.totalMarks;
      final percentageCompare = bPercentage.compareTo(aPercentage);
      if (percentageCompare != 0) return percentageCompare;
      final scoreCompare = b.totalScore.compareTo(a.totalScore);
      if (scoreCompare != 0) return scoreCompare;
      return b.attemptedTests.compareTo(a.attemptedTests);
    });

    return entries;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Leaderboard'),
      ),
      body: FutureBuilder<List<_LeaderboardEntry>>(
        future: _loadLeaderboard(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final entries = snapshot.data!;
          if (entries.isEmpty) {
            return const Center(
              child: Text('No test submissions yet for this semester.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              final percentage = entry.totalMarks == 0
                  ? 0
                  : ((entry.totalScore / entry.totalMarks) * 100).round();

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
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
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: _rankColor(index),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.studentName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tests attempted: ${entry.attemptedTests}',
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${entry.totalScore}/${entry.totalMarks}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$percentage%',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Color _rankColor(int index) {
    if (index == 0) return const Color(0xFFD4AF37);
    if (index == 1) return const Color(0xFFC0C0C0);
    if (index == 2) return const Color(0xFFCD7F32);
    return Colors.indigo;
  }
}

class _LeaderboardAccumulator {
  final String studentId;
  final int totalScore;
  final int totalMarks;
  final int attemptedTests;

  const _LeaderboardAccumulator({
    required this.studentId,
    required this.totalScore,
    required this.totalMarks,
    required this.attemptedTests,
  });

  _LeaderboardAccumulator copyWith({
    int? totalScore,
    int? totalMarks,
    int? attemptedTests,
  }) {
    return _LeaderboardAccumulator(
      studentId: studentId,
      totalScore: totalScore ?? this.totalScore,
      totalMarks: totalMarks ?? this.totalMarks,
      attemptedTests: attemptedTests ?? this.attemptedTests,
    );
  }
}

class _LeaderboardEntry {
  final String studentId;
  final String studentName;
  final int totalScore;
  final int totalMarks;
  final int attemptedTests;

  const _LeaderboardEntry({
    required this.studentId,
    required this.studentName,
    required this.totalScore,
    required this.totalMarks,
    required this.attemptedTests,
  });
}
