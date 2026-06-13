import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class StudentAttendanceScreen extends StatelessWidget {
  const StudentAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text("Attendance"),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
      ),

      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get(),
        builder: (context, userSnap) {

          if (!userSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final userData =
          userSnap.data!.data() as Map<String, dynamic>;

          final regId = userData['regId'];
          final semesterId = userData['semesterId'];

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection("subjects")
                .where("semesterId", isEqualTo: semesterId)
                .snapshots(),
            builder: (context, subjectSnap) {

              if (!subjectSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              // subjectId -> subjectName
              final subjectNames = {
                for (var doc in subjectSnap.data!.docs)
                  doc.id: doc["name"]
              };

              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collectionGroup("records")
                    .snapshots(),
                builder: (context, snap) {

                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snap.data!.docs;

                  int total = 0;
                  int present = 0;

                  Map<String, List<bool>> subjectAttendance = {};

                  for (var doc in docs) {
                    final path = doc.reference.path;


                    if (!path.startsWith("attendance/$semesterId/")) continue;


                    if (doc.id != regId) continue;

                    final isPresent = doc["status"] == "present";

                    total++;
                    if (isPresent) present++;

                    final parts = path.split("/");
                    final subjectSlot = parts[3];
                    final subjectId = subjectSlot.split("_")[0];

                    subjectAttendance.putIfAbsent(subjectId, () => []);
                    subjectAttendance[subjectId]!.add(isPresent);
                  }

                  final overallPercent = total == 0
                      ? 0
                      : (present / total) * 100;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        const SizedBox(height: 10),

                      // OVerall attendence
                        Card(
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Text(
                                  "${overallPercent.toStringAsFixed(0)}%",
                                  style: const TextStyle(
                                    fontSize: 42,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Overall",
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      "Attendance",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        const Text(
                          "By Subject",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Expanded(
                          child: ListView.separated(
                            itemCount: subjectAttendance.length,
                            separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                            itemBuilder: (context, index) {

                              final entry =
                              subjectAttendance.entries.elementAt(index);

                              final subjectId = entry.key;
                              final list = entry.value;

                              final presentCount = list.where((e) => e).length;
                              final totalCount = list.length;

                              final subjectName =
                                  subjectNames[subjectId] ?? subjectId;

                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      subjectName,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      "$presentCount / $totalCount",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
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