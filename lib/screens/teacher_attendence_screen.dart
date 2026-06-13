import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TeacherAttendanceScreen extends StatefulWidget {
  final String? initialSemester;
  final String? initialSubject;
  final int? initialSlot;

  const TeacherAttendanceScreen({
    super.key,
    this.initialSemester,
    this.initialSubject,
    this.initialSlot,
  });

  @override
  State<TeacherAttendanceScreen> createState() =>
      _TeacherAttendanceScreenState();
}

class _TeacherAttendanceScreenState
    extends State<TeacherAttendanceScreen> {

  final teacherId = FirebaseAuth.instance.currentUser!.uid;

  String? selectedSemester;
  String? selectedSubject;
  int selectedSlot = 1;

  List<Map<String, dynamic>> students = [];
  Map<String, bool> attendanceMap = {};

  bool isLoading = false;

  final absentController = TextEditingController();
  final FocusNode _inputFocus = FocusNode();

  List<int> absentRolls = [];

  String get todayDate {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  @override
  void initState() {
    super.initState();

    selectedSemester = widget.initialSemester;
    selectedSubject = widget.initialSubject;
    selectedSlot = widget.initialSlot ?? 1;

    if (selectedSemester != null && selectedSubject != null) {
      loadData();
    }
  }

  // ================= LOAD =================
  Future<void> loadData() async {
    if (selectedSemester == null || selectedSubject == null) return;

    setState(() => isLoading = true);

    final snap = await FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'student')
        .where('semesterId', isEqualTo: selectedSemester)
        .get();

    students = snap.docs.map((doc) {
      final d = doc.data();
      return {
        "regId": d['regId'],
        "rollNo": d['rollNo'] ?? 9999,
      };
    }).toList();

    students.sort((a, b) =>
        (a['rollNo'] as int).compareTo(b['rollNo'] as int));

    attendanceMap.clear();
    absentRolls.clear();

    for (var s in students) {
      attendanceMap[s['regId']] = true;
    }

    final existing = await FirebaseFirestore.instance
        .collection('attendance')
        .doc(selectedSemester)
        .collection(todayDate)
        .doc('${selectedSubject}_$selectedSlot')
        .collection('records')
        .get();

    for (var doc in existing.docs) {
      attendanceMap[doc.id] = doc['status'] == 'present';

      if (doc['status'] == 'absent') {
        final student = students.firstWhere(
              (s) => s['regId'] == doc.id,
          orElse: () => {},
        );
        if (student.isNotEmpty) {
          absentRolls.add(student['rollNo']);
        }
      }
    }

    setState(() => isLoading = false);
  }

  void updateAttendanceFromAbsent() {
    for (var s in students) {
      attendanceMap[s['regId']] =
      !absentRolls.contains(s['rollNo']);
    }
    setState(() {});
  }

  Future<void> save() async {
    final ref = FirebaseFirestore.instance
        .collection('attendance')
        .doc(selectedSemester)
        .collection(todayDate)
        .doc('${selectedSubject}_$selectedSlot')
        .collection('records');

    for (var e in attendanceMap.entries) {
      await ref.doc(e.key).set({
        'status': e.value ? 'present' : 'absent',
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Saved")),
    );
  }

  @override
  void dispose() {
    absentController.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Attendance")),

      floatingActionButton: FloatingActionButton(
        onPressed: save,
        child: const Icon(Icons.check),
      ),

      body: Column(
        children: [

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ===== SEMESTER (FILTERED) =====
                const Text("Semester",
                    style: TextStyle(fontWeight: FontWeight.w600)),

                const SizedBox(height: 8),

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection("subjects")
                      .where("teacherIds", arrayContains: teacherId)
                      .snapshots(),
                  builder: (context, snap) {

                    if (!snap.hasData) {
                      return const SizedBox(
                        height: 40,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    final semesters = snap.data!.docs
                        .map((d) => d["semesterId"] as String)
                        .toSet()
                        .toList();

                    if (semesters.isEmpty) {
                      return Container(
                        height: 50,
                        alignment: Alignment.center,
                        child: const Text(
                          "You have no assigned classes",
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }


                    return SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: semesters.length,
                        separatorBuilder: (_, __) =>
                        const SizedBox(width: 8),
                        itemBuilder: (context, i) {
                          final sem = semesters[i];
                          final selected = selectedSemester == sem;

                          return ChoiceChip(
                            label: Text(sem),
                            selected: selected,
                            onSelected: (_) {
                              setState(() {
                                selectedSemester = sem;
                                selectedSubject = null;
                              });
                            },
                          );
                        },
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // ===== SUBJECT =====
                if (selectedSemester != null) ...[
                  const Text("Subject",
                      style: TextStyle(fontWeight: FontWeight.w600)),

                  const SizedBox(height: 8),

                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("subjects")
                        .where("semesterId",
                        isEqualTo: selectedSemester)
                        .where("teacherIds",
                        arrayContains: teacherId)
                        .snapshots(),
                    builder: (context, snap) {

                      if (!snap.hasData) return const SizedBox();

                      final docs = snap.data!.docs;

                      return SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: docs.length,
                          separatorBuilder: (_, __) =>
                          const SizedBox(width: 8),
                          itemBuilder: (context, i) {
                            final d = docs[i];
                            final selected =
                                selectedSubject == d.id;

                            return ChoiceChip(
                              label: Text(d["name"]),
                              selected: selected,
                              onSelected: (_) {
                                setState(() =>
                                selectedSubject = d.id);
                                loadData();
                              },
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],

                const SizedBox(height: 16),

                // ===== ABSENT INPUT =====
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    const Text(
                      "Mark Absentees",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),

                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: absentController,
                            focusNode: _inputFocus,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            decoration: InputDecoration(
                              hintText: "Enter roll number",
                              filled: true,
                              fillColor: Colors.grey.shade100,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onSubmitted: (val) {
                              final roll = int.tryParse(val.trim());
                              if (roll != null &&
                                  !absentRolls.contains(roll)) {
                                absentRolls.add(roll);
                                absentController.clear();
                                updateAttendanceFromAbsent();
                              }
                              FocusScope.of(context)
                                  .requestFocus(_inputFocus);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            FocusScope.of(context).unfocus();
                          },
                          child: const Text("Done"),
                        )
                      ],
                    ),

                    const SizedBox(height: 10),

                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: absentRolls.map((roll) {
                        return Chip(
                          label: Text(roll.toString()),
                          deleteIcon:
                          const Icon(Icons.close, size: 18),
                          onDeleted: () {
                            absentRolls.remove(roll);
                            updateAttendanceFromAbsent();
                          },
                        );
                      }).toList(),
                    ),
                  ],
                )
              ],
            ),
          ),

          // ===== GRID =====
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.2,
              ),
              itemCount: students.length,
              itemBuilder: (context, i) {
                final s = students[i];
                final regId = s['regId'];
                final roll = s['rollNo'];
                final present =
                    attendanceMap[regId] ?? true;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      attendanceMap[regId] = !present;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: present
                          ? Colors.green.shade300
                          : Colors.red.shade300,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        roll.toString(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}