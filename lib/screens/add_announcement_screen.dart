import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddAnnouncementScreen extends StatefulWidget {
  const AddAnnouncementScreen({super.key});

  @override
  State<AddAnnouncementScreen> createState() =>
      _AddAnnouncementScreenState();
}

class _AddAnnouncementScreenState
    extends State<AddAnnouncementScreen> {
  final titleController = TextEditingController();
  final contentController = TextEditingController();

  String role = "";
  bool isCR = false;

  bool loading = false;

  @override
  void initState() {
    super.initState();
    _initUser();
  }

  Future<void> _initUser() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    var userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();

    role = userDoc["role"];
    isCR = userDoc.data()?["isCR"] ?? false;

    setState(() {});
  }

  Future<void> _submit() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    String title = titleController.text.trim();
    String content = contentController.text.trim();

    if (title.isEmpty || content.isEmpty) return;

    // Permission check
    if (!(role == "teacher" || role == "admin" || isCR)) {
      return;
    }

    setState(() => loading = true);

    var userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();

    await FirebaseFirestore.instance
        .collection("announcements")
        .add({
      "title": title,
      "content": content,
      "senderId": uid,
      "senderName": userDoc["name"],
      "senderRole": role == "admin"
          ? "admin"
          : role == "teacher"
          ? "teacher"
          : "cr",
      "timestamp": Timestamp.now(),
    });

    setState(() => loading = false);

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    bool canPost = role == "teacher" || role == "admin" || isCR;

    return Scaffold(
      appBar: AppBar(title: const Text("Add Announcement")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // TITLE
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: "Title",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            // CONTENT
            TextField(
              controller: contentController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: "Content",
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            // SUBMIT
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (!canPost || loading) ? null : _submit,
                child: loading
                    ? const CircularProgressIndicator(
                  color: Colors.white,
                )
                    : const Text("Post Announcement"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}