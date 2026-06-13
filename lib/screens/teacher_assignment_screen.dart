import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'create_assignment_screen.dart';
import 'assignment_detail_screen.dart';

class TeacherAssignmentScreen extends StatelessWidget {
  const TeacherAssignmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      appBar: AppBar(
        title: const Text("Assignments"),
        elevation: 0,
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("assignments")
            .where("teacherId", isEqualTo: uid)
            .orderBy("createdAt", descending: true)
            .snapshots(),
        builder: (context, snap) {

          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs;

          // ================= EMPTY STATE =================
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

                  const Icon(Icons.assignment_outlined, size: 60, color: Colors.grey),

                  const SizedBox(height: 12),

                  const Text(
                    "No assignments yet",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),

                  const SizedBox(height: 16),

                  FilledButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CreateAssignmentScreen(),
                        ),
                      );
                    },
                    child: const Text("Create Assignment"),
                  )
                ],
              ),
            );
          }

          // ================= LIST =================
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final a = docs[index];

              final deadline = (a["deadline"] as Timestamp).toDate();

              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AssignmentDetailScreen(
                        assignmentId: a.id,
                        data: a.data() as Map<String, dynamic>,
                      ),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 10,
                        color: Colors.black.withOpacity(0.05),
                      )
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // TITLE
                      Text(
                        a["title"],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 6),

                      // GROUP
                      Text(
                        a["groupName"] ?? "",
                        style: TextStyle(color: Colors.grey[600]),
                      ),

                      const SizedBox(height: 8),

                      // DEADLINE
                      Row(
                        children: [
                          const Icon(Icons.schedule, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            deadline.toString(),
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // FILE
                      if (a["fileUrl"] != null)
                        Row(
                          children: const [
                            Icon(Icons.attach_file, size: 16),
                            SizedBox(width: 6),
                            Text("PDF attached"),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),

      // ================= FAB =================
      floatingActionButton: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("assignments")
            .where("teacherId", isEqualTo: uid)
            .snapshots(),
        builder: (context, snap) {

          if (!snap.hasData) return const SizedBox();

          final docs = snap.data!.docs;

          if (docs.isEmpty) return const SizedBox();

          return FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CreateAssignmentScreen(),
                ),
              );
            },
            child: const Icon(Icons.add),
          );
        },
      ),
    );
  }
}