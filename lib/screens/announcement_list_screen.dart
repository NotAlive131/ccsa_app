import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'add_announcement_screen.dart';

class AnnouncementListScreen extends StatefulWidget {
  const AnnouncementListScreen({super.key});

  @override
  State<AnnouncementListScreen> createState() =>
      _AnnouncementListScreenState();
}

class _AnnouncementListScreenState
    extends State<AnnouncementListScreen> {
  String role = "";
  bool isCR = false;
  bool canPost = false;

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

    canPost = (role == "teacher" || role == "admin" || isCR);

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Announcements")),

      // ✅ FAB only for allowed users
      floatingActionButton: canPost
          ? FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddAnnouncementScreen(),
            ),
          );
        },
        child: const Icon(Icons.add),
      )
          : null,

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("announcements")
            .orderBy("timestamp", descending: true)
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Text("No announcements yet"),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final data =
              docs[i].data() as Map<String, dynamic>;

              return _AnnouncementCard(
                id: docs[i].id,
                data: data,
              );
            },
          );
        },
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;

  const _AnnouncementCard({
    required this.id,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser!.uid;

    String title = data["title"] ?? "";
    String sender = data["senderName"] ?? "";
    String role = data["senderRole"] ?? "";
    Timestamp timestamp = data["timestamp"];

    bool canModify =
        currentUid == data["senderId"] || role == "admin";

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              if (canModify)
                PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: "edit",
                      child: Text("Edit"),
                    ),
                    const PopupMenuItem(
                      value: "delete",
                      child: Text("Delete"),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == "delete") {
                      _delete(context);
                    } else {
                      _edit(context);
                    }
                  },
                )
            ],
          ),

          const SizedBox(height: 6),

          Text(sender),

          const SizedBox(height: 6),

          Text(
            _formatTime(timestamp),
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }

  void _delete(BuildContext context) async {
    await FirebaseFirestore.instance
        .collection("announcements")
        .doc(id)
        .delete();
  }

  void _edit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditAnnouncementScreen(
          id: id,
          data: data,
        ),
      ),
    );
  }

  String _formatTime(Timestamp timestamp) {
    final t = timestamp.toDate();
    return "${t.day}/${t.month}/${t.year}";
  }
}

class EditAnnouncementScreen extends StatefulWidget {
  final String id;
  final Map<String, dynamic> data;

  const EditAnnouncementScreen({
    super.key,
    required this.id,
    required this.data,
  });

  @override
  State<EditAnnouncementScreen> createState() =>
      _EditAnnouncementScreenState();
}

class _EditAnnouncementScreenState
    extends State<EditAnnouncementScreen> {
  late TextEditingController titleController;
  late TextEditingController contentController;

  bool loading = false;

  @override
  void initState() {
    super.initState();

    titleController =
        TextEditingController(text: widget.data["title"]);
    contentController =
        TextEditingController(text: widget.data["content"]);
  }

  Future<void> _update() async {
    setState(() => loading = true);

    await FirebaseFirestore.instance
        .collection("announcements")
        .doc(widget.id)
        .update({
      "title": titleController.text.trim(),
      "content": contentController.text.trim(),
    });

    setState(() => loading = false);

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Announcement")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: titleController),
            const SizedBox(height: 12),
            TextField(
              controller: contentController,
              maxLines: 5,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: loading ? null : _update,
              child: const Text("Update"),
            )
          ],
        ),
      ),
    );
  }
}