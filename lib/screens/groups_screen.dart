import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_screen.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  Future<Map<String, dynamic>> getUserData() async {
    String uid = FirebaseAuth.instance.currentUser!.uid;

    var doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();

    return doc.data() ?? {};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Groups")),
      body: FutureBuilder(
        future: getUserData(),
        builder: (context, snapshot) {

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          var user = snapshot.data as Map<String, dynamic>;

          final role = user["role"] ?? "unknown";

          //For student
          if (role == "student") {
            final semester = user["semesterId"] ?? "";

            if (semester.isEmpty) {
              return const Center(child: Text("Invalid semester data"));
            }

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("groups")
                  .where("semesterId", isEqualTo: semester)
                  .snapshots(),
              builder: (context, snap) {

                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var groups = snap.data!.docs;

                if (groups.isEmpty) {
                  return const Center(child: Text("No groups found"));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    var group = groups[index];
                    return _groupCard(context, group);
                  },
                );
              },
            );
          }

          //for Teacher
          else if (role == "teacher") {
            String uid = FirebaseAuth.instance.currentUser!.uid;

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("groups")
                  .where("teacherIds", arrayContains: uid)
                  .snapshots(),
              builder: (context, snap) {

                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var groups = snap.data!.docs;

                if (groups.isEmpty) {
                  return const Center(child: Text("No groups assigned"));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    var group = groups[index];
                    return _groupCard(context, group);
                  },
                );
              },
            );
          }

          return const Center(child: Text("Invalid role"));
        },
      ),
    );
  }

  Widget _groupCard(BuildContext context, QueryDocumentSnapshot group) {

    final subjectName = group["subjectName"] ?? "Unnamed";
    final teacherNames =
        (group["teacherNames"] as List?)?.join(", ") ?? "No teachers";

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade100,
          child: const Icon(Icons.groups),
        ),
        title: Text(subjectName),
        subtitle: Text("Teacher: $teacherNames"),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(groupId: group.id),
            ),
          );
        },
      ),
    );
  }
}