import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class TeacherSubjectAttendanceScreen extends StatefulWidget {
  const TeacherSubjectAttendanceScreen({super.key});

  @override
  State<TeacherSubjectAttendanceScreen> createState() =>
      _TeacherSubjectAttendanceScreenState();
}

class _TeacherSubjectAttendanceScreenState
    extends State<TeacherSubjectAttendanceScreen> {
  late Future<List<_SubjectAttendanceGroup>> _attendanceFuture;
  final Set<String> _expandedCards = {};

  @override
  void initState() {
    super.initState();
    _attendanceFuture = _loadAttendanceData();
  }

  String get _todayDate {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  Future<void> _refresh() async {
    final future = _loadAttendanceData();
    setState(() => _attendanceFuture = future);
    await future;
  }

  Future<List<_SubjectAttendanceGroup>> _loadAttendanceData() async {
    final teacherId = FirebaseAuth.instance.currentUser?.uid;
    if (teacherId == null) return [];

    final subjectSnap = await FirebaseFirestore.instance
        .collection('subjects')
        .where('teacherIds', arrayContains: teacherId)
        .get();

    if (subjectSnap.docs.isEmpty) return [];

    final groupsByKey = <String, _SubjectAttendanceGroup>{};
    final subjectIdsBySemester = <String, Set<String>>{};

    for (final doc in subjectSnap.docs) {
      final data = doc.data();
      final semesterId = data['semesterId'] as String? ?? '';
      final subjectId = doc.id;
      final key = '$semesterId::$subjectId';

      subjectIdsBySemester.putIfAbsent(semesterId, () => <String>{}).add(subjectId);
      groupsByKey[key] = _SubjectAttendanceGroup(
        semesterId: semesterId,
        subjectId: subjectId,
        subjectName: (data['name'] as String?)?.trim().isNotEmpty == true
            ? data['name'] as String
            : subjectId,
      );
    }

    final studentsBySemester = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    for (final semesterId in subjectIdsBySemester.keys) {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'student')
          .where('semesterId', isEqualTo: semesterId)
          .get();
      studentsBySemester[semesterId] = snap.docs;
    }

    for (final entry in groupsByKey.entries) {
      final group = entry.value;
      final students = studentsBySemester[group.semesterId] ?? [];

      for (final studentDoc in students) {
        final data = studentDoc.data();
        final regId = data['regId'] as String?;
        if (regId == null || regId.isEmpty) continue;

        group.students[regId] = _StudentAttendanceRow(
          regId: regId,
          name: (data['name'] as String?)?.trim().isNotEmpty == true
              ? data['name'] as String
              : 'Unknown Student',
          rollNo: data['rollNo'],
        );
      }
    }

    final recordsSnap = await FirebaseFirestore.instance
        .collectionGroup('records')
        .get();

    for (final doc in recordsSnap.docs) {
      final parts = doc.reference.path.split('/');
      if (parts.length < 6 || parts[0] != 'attendance') continue;

      final semesterId = parts[1];
      final dateStr = parts[2];
      if (dateStr.compareTo(_todayDate) > 0) continue;

      final subjectSlot = parts[3];
      final subjectId = subjectSlot.split('_').first;
      final key = '$semesterId::$subjectId';
      final group = groupsByKey[key];
      if (group == null) continue;

      final student = group.students[doc.id];
      if (student == null) continue;

      student.totalClasses++;
      if (doc.data()['status'] == 'present') {
        student.attendedClasses++;
      }
    }

    final groups = groupsByKey.values.toList()
      ..sort((a, b) {
        final semesterCompare = a.semesterId.compareTo(b.semesterId);
        if (semesterCompare != 0) return semesterCompare;
        return a.subjectName.compareTo(b.subjectName);
      });

    for (final group in groups) {
      group.sortedStudents = group.students.values.toList()
        ..sort((a, b) {
          final rollCompare = a.rollNoSortValue.compareTo(b.rollNoSortValue);
          if (rollCompare != 0) return rollCompare;
          return a.name.compareTo(b.name);
        });
    }

    return groups;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text("Subject Attendance"),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<_SubjectAttendanceGroup>>(
          future: _attendanceFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 120),
                  Center(
                    child: Text(
                      "Unable to load subject attendance.",
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              );
            }

            final groups = snapshot.data ?? [];
            if (groups.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 120),
                  Center(
                    child: Text(
                      "No assigned subjects found.",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: groups.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final group = groups[index];
                return _subjectCard(group);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _subjectCard(_SubjectAttendanceGroup group) {
    final isExpanded = _expandedCards.contains(group.key);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            color: Colors.black.withOpacity(0.05),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedCards.remove(group.key);
                  } else {
                    _expandedCards.add(group.key);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.subjectName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Semester ${group.semesterId}",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "${group.sortedStudents.length} students",
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(Icons.keyboard_arrow_down),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 200),
              crossFadeState: isExpanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  "Tap to view attendance details",
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ),
              secondChild: Column(
                children: [
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F7FB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(
                            "Student",
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            "Roll No",
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            "Attendance",
                            textAlign: TextAlign.right,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (group.sortedStudents.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        "No students found for this subject.",
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: group.sortedStudents.length,
                      separatorBuilder: (_, __) => const Divider(height: 18),
                      itemBuilder: (context, index) {
                        final student = group.sortedStudents[index];
                        return Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                student.name,
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(student.rollNoDisplay),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                "${student.attendedClasses}/${student.totalClasses}",
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectAttendanceGroup {
  _SubjectAttendanceGroup({
    required this.semesterId,
    required this.subjectId,
    required this.subjectName,
  });

  final String semesterId;
  final String subjectId;
  final String subjectName;
  final Map<String, _StudentAttendanceRow> students = {};
  List<_StudentAttendanceRow> sortedStudents = [];

  String get key => '$semesterId::$subjectId';
}

class _StudentAttendanceRow {
  _StudentAttendanceRow({
    required this.regId,
    required this.name,
    required this.rollNo,
  });

  final String regId;
  final String name;
  final dynamic rollNo;
  int attendedClasses = 0;
  int totalClasses = 0;

  int get rollNoSortValue {
    if (rollNo is int) return rollNo as int;
    return int.tryParse('$rollNo') ?? 9999;
  }

  String get rollNoDisplay {
    final value = '$rollNo'.trim();
    if (value.isEmpty || value == 'null') return '--';
    return value;
  }
}
