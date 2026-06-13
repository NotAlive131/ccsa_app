import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class TeacherAttendanceViewScreen extends StatefulWidget {
  const TeacherAttendanceViewScreen({super.key});

  @override
  State<TeacherAttendanceViewScreen> createState() =>
      _TeacherAttendanceViewScreenState();
}

enum _DateMode { today, thisMonth, manualRange }

class _TeacherAttendanceViewScreenState
    extends State<TeacherAttendanceViewScreen> {
  final teacherId = FirebaseAuth.instance.currentUser!.uid;

  String? selectedSemester;
  String? selectedSubject;
  String? selectedSubjectName;

  _DateMode dateMode = _DateMode.today;
  DateTime selectedDate = DateTime.now();
  DateTime startDate = DateTime.now();
  DateTime endDate = DateTime.now();

  List<_AttendanceStudentRow> students = [];
  int classSessionsInRange = 0;
  bool loading = false;
  bool hasLoaded = false;
  String? dataNotice;

  bool get canUseDateControls =>
      selectedSemester != null && selectedSubject != null;

  bool get canExport =>
      canUseDateControls &&
      hasLoaded &&
      students.isNotEmpty &&
      classSessionsInRange > 0;

  bool get isSingleDayMode => dateMode == _DateMode.today;

  String format(DateTime d) {
    return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
  }

  DateTime get _effectiveStartDate {
    if (dateMode == _DateMode.today) {
      return DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    }
    if (dateMode == _DateMode.thisMonth) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, 1);
    }
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return start.isAfter(end) ? end : start;
  }

  DateTime get _effectiveEndDate {
    if (dateMode == _DateMode.today) {
      return DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    }
    if (dateMode == _DateMode.thisMonth) {
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day);
    }
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return start.isAfter(end) ? start : end;
  }

  Future<void> _autoLoadIfReady() async {
    if (!canUseDateControls) return;
    await loadAttendance();
  }

  Future<void> loadAttendance() async {
    if (!canUseDateControls) return;

    setState(() {
      loading = true;
      hasLoaded = false;
      dataNotice = null;
      classSessionsInRange = 0;
    });

    try {
      final studentSnap = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'student')
          .where('semesterId', isEqualTo: selectedSemester)
          .get();

      final rows = studentSnap.docs.map((doc) {
        final d = doc.data();
        return _AttendanceStudentRow(
          regId: d['regId'] as String? ?? '',
          rollNo: d['rollNo'],
          name: (d['name'] as String?)?.trim().isNotEmpty == true
              ? d['name'] as String
              : 'Unknown Student',
        );
      }).where((row) => row.regId.isNotEmpty).toList()
        ..sort((a, b) {
          final rollCompare = a.rollNoSortValue.compareTo(b.rollNoSortValue);
          if (rollCompare != 0) return rollCompare;
          return a.name.compareTo(b.name);
        });

      final rowByRegId = {
        for (final row in rows) row.regId: row,
      };

      int sessionCount = 0;
      final sessionKeys = <String>{};
      final rangeStart = format(_effectiveStartDate);
      final rangeEnd = format(_effectiveEndDate);

      final recordsSnap = await FirebaseFirestore.instance
          .collectionGroup('records')
          .get();

      for (final record in recordsSnap.docs) {
        final parts = record.reference.path.split('/');
        if (parts.length < 6 || parts[0] != 'attendance') continue;

        final semesterId = parts[1];
        final dateStr = parts[2];
        final sessionId = parts[3];

        if (semesterId != selectedSemester) continue;
        if (dateStr.compareTo(rangeStart) < 0 || dateStr.compareTo(rangeEnd) > 0) {
          continue;
        }
        if (_sessionSubjectId(sessionId) != selectedSubject) continue;

        sessionKeys.add('$semesterId/$dateStr/$sessionId');

        final row = rowByRegId[record.id];
        if (row == null) continue;

        row.totalClasses++;
        if (record.data()['status'] == 'present') {
          row.attendedClasses++;
        }
      }

      sessionCount = sessionKeys.length;

      String? notice;
      if (rows.isEmpty) {
        notice = "No students found for the selected semester.";
      } else if (sessionCount == 0) {
        notice = isSingleDayMode
            ? "No attendance was recorded for ${format(_effectiveStartDate)}."
            : "No attendance records were found in the selected period.";
      }

      if (!mounted) return;
      setState(() {
        students = rows;
        classSessionsInRange = sessionCount;
        hasLoaded = true;
        dataNotice = notice;
      });
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<File> generateCSV() async {
    final buffer = StringBuffer();

    if (isSingleDayMode) {
      buffer.writeln("Roll,Name,Status,Present Classes,Total Classes");
      for (final student in students) {
        buffer.writeln(
          "${student.rollNoDisplay},${_csvEscape(student.name)},${student.statusLabel},${student.attendedClasses},${student.totalClasses}",
        );
      }
    } else {
      buffer.writeln("Roll,Name,Attended Classes,Total Classes,Percentage");
      for (final student in students) {
        buffer.writeln(
          "${student.rollNoDisplay},${_csvEscape(student.name)},${student.attendedClasses},${student.totalClasses},${student.percentageLabel}",
        );
      }
    }

    final dir = await getTemporaryDirectory();
    final fileName = isSingleDayMode
        ? "attendance_${selectedSubjectName}_${format(_effectiveStartDate)}.csv"
        : "attendance_${selectedSubjectName}_${format(_effectiveStartDate)}_${format(_effectiveEndDate)}.csv";

    final file = File("${dir.path}/$fileName");
    await file.writeAsString(buffer.toString());
    return file;
  }

  Future<void> exportCSV() async {
    if (!canExport) return;

    final file = await generateCSV();
    await Share.shareXFiles([XFile(file.path)]);
  }

  String _csvEscape(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  String _sessionSubjectId(String sessionId) {
    final separatorIndex = sessionId.lastIndexOf('_');
    if (separatorIndex <= 0) return sessionId;
    return sessionId.substring(0, separatorIndex);
  }

  Future<void> _pickSingleDate() async {
    if (!canUseDateControls) return;

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked == null) return;

    setState(() => selectedDate = picked);
    await _autoLoadIfReady();
  }

  Future<void> _pickRangeStart() async {
    if (!canUseDateControls) return;

    final picked = await showDatePicker(
      context: context,
      initialDate: startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked == null) return;

    setState(() {
      startDate = picked;
      if (startDate.isAfter(endDate)) {
        endDate = picked;
      }
    });
    await _autoLoadIfReady();
  }

  Future<void> _pickRangeEnd() async {
    if (!canUseDateControls) return;

    final picked = await showDatePicker(
      context: context,
      initialDate: endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked == null) return;

    setState(() {
      endDate = picked;
      if (endDate.isBefore(startDate)) {
        startDate = picked;
      }
    });
    await _autoLoadIfReady();
  }

  Future<void> _setDateMode(_DateMode mode) async {
    if (!canUseDateControls) return;

    setState(() {
      dateMode = mode;
      if (mode == _DateMode.today) {
        selectedDate = DateTime.now();
      } else if (mode == _DateMode.thisMonth) {
        final now = DateTime.now();
        startDate = DateTime(now.year, now.month, 1);
        endDate = DateTime(now.year, now.month, now.day);
      }
    });

    await _autoLoadIfReady();
  }

  Widget _buildResultHeader() {
    if (!canUseDateControls) {
      return _emptyBox("Select semester and subject to view attendance.");
    }

    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!hasLoaded) {
      return _emptyBox("Choose a date option to load attendance.");
    }

    if (dataNotice != null) {
      return _emptyBox(dataNotice!);
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                isSingleDayMode
                    ? "Showing ${format(_effectiveStartDate)}"
                    : "Showing ${format(_effectiveStartDate)} to ${format(_effectiveEndDate)}",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (!isSingleDayMode)
              Text(
                "$classSessionsInRange classes",
                style: TextStyle(color: Colors.grey[600]),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: GridView.builder(
            itemCount: students.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.2,
            ),
            itemBuilder: (context, i) {
              final student = students[i];
              return Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: student.backgroundColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: student.borderColor),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      student.rollNoDisplay,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Center(
                        child: Text(
                          student.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          softWrap: true,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, height: 1.2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isSingleDayMode
                          ? student.statusLabel
                          : "${student.attendedClasses}/${student.totalClasses}",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateControlsEnabled = canUseDateControls;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: const Text("Attendance Viewer")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _title("Semester"),
                  const SizedBox(height: 10),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("subjects")
                        .where("teacherIds", arrayContains: teacherId)
                        .snapshots(),
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final semesters = snap.data!.docs
                          .map((d) => d["semesterId"] as String)
                          .toSet()
                          .toList()
                        ..sort();

                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: semesters.map((sem) {
                          return ChoiceChip(
                            label: Text(sem),
                            selected: selectedSemester == sem,
                            selectedColor: Colors.blue.shade100,
                            onSelected: (_) async {
                              setState(() {
                                selectedSemester = sem;
                                selectedSubject = null;
                                selectedSubjectName = null;
                                students = [];
                                hasLoaded = false;
                                dataNotice = null;
                                classSessionsInRange = 0;
                              });
                            },
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  if (selectedSemester != null) ...[
                    _title("Subject"),
                    const SizedBox(height: 10),
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection("subjects")
                          .where("semesterId", isEqualTo: selectedSemester)
                          .where("teacherIds", arrayContains: teacherId)
                          .snapshots(),
                      builder: (context, snap) {
                        if (!snap.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: snap.data!.docs.map((d) {
                            return ChoiceChip(
                              label: Text(d["name"]),
                              selected: selectedSubject == d.id,
                              selectedColor: Colors.green.shade100,
                              onSelected: (_) async {
                                setState(() {
                                  selectedSubject = d.id;
                                  selectedSubjectName = d["name"];
                                  classSessionsInRange = 0;
                                });
                                await _autoLoadIfReady();
                              },
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Opacity(
              opacity: dateControlsEnabled ? 1 : 0.55,
              child: _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title("Date"),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text("Today"),
                          selected: dateMode == _DateMode.today,
                          onSelected: dateControlsEnabled
                              ? (_) => _setDateMode(_DateMode.today)
                              : null,
                        ),
                        ChoiceChip(
                          label: const Text("This Month"),
                          selected: dateMode == _DateMode.thisMonth,
                          onSelected: dateControlsEnabled
                              ? (_) => _setDateMode(_DateMode.thisMonth)
                              : null,
                        ),
                        ChoiceChip(
                          label: const Text("Manual Range"),
                          selected: dateMode == _DateMode.manualRange,
                          onSelected: dateControlsEnabled
                              ? (_) => _setDateMode(_DateMode.manualRange)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (dateMode == _DateMode.today)
                      ActionChip(
                        label: Text(format(selectedDate)),
                        onPressed: dateControlsEnabled ? _pickSingleDate : null,
                      ),
                    if (dateMode == _DateMode.thisMonth)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F7FB),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "${format(DateTime(now.year, now.month, 1))} to ${format(DateTime(now.year, now.month, now.day))}",
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ),
                    if (dateMode == _DateMode.manualRange)
                      Row(
                        children: [
                          Expanded(
                            child: ActionChip(
                              label: Text(format(_effectiveStartDate)),
                              onPressed:
                                  dateControlsEnabled ? _pickRangeStart : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ActionChip(
                              label: Text(format(_effectiveEndDate)),
                              onPressed:
                                  dateControlsEnabled ? _pickRangeEnd : null,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Opacity(
              opacity: canExport ? 1 : 0.55,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: canExport ? exportCSV : null,
                  icon: const Icon(Icons.download),
                  label: const Text("Export"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: _buildResultHeader()),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  Widget _title(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 15,
      ),
    );
  }

  Widget _emptyBox(String text) {
    return Center(
      child: Text(text, style: const TextStyle(color: Colors.grey)),
    );
  }
}

class _AttendanceStudentRow {
  _AttendanceStudentRow({
    required this.regId,
    required this.rollNo,
    required this.name,
  });

  final String regId;
  final dynamic rollNo;
  final String name;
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

  String get statusLabel {
    if (totalClasses == 0) return "No record";
    if (attendedClasses == totalClasses) return "Present";
    if (attendedClasses == 0) return "Absent";
    return "$attendedClasses/$totalClasses";
  }

  String get percentageLabel {
    if (totalClasses == 0) return "0%";
    final percent = (attendedClasses / totalClasses) * 100;
    return "${percent.toStringAsFixed(1)}%";
  }

  Color get backgroundColor {
    if (totalClasses == 0) return Colors.grey.shade100;
    if (attendedClasses == totalClasses) return Colors.green.shade100;
    if (attendedClasses == 0) return Colors.red.shade100;
    return Colors.orange.shade100;
  }

  Color get borderColor {
    if (totalClasses == 0) return Colors.grey.shade400;
    if (attendedClasses == totalClasses) return Colors.green;
    if (attendedClasses == 0) return Colors.red;
    return Colors.orange;
  }
}
