import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class ChatScreen extends StatefulWidget {
  final String groupId;

  const ChatScreen({super.key, required this.groupId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final ImagePicker picker = ImagePicker();

  final String cloudName = "ddbjtq6aj";
  final String uploadPreset = "ccsa_app";

  Future<String?> uploadToCloudinary(File file) async {
    final url =
        "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

    var request = http.MultipartRequest("POST", Uri.parse(url))
      ..fields["upload_preset"] = uploadPreset
      ..files.add(await http.MultipartFile.fromPath("file", file.path));

    var response = await request.send();

    if (response.statusCode == 200) {
      final resData = json.decode(await response.stream.bytesToString());
      return resData["secure_url"];
    }

    return null;
  }

  Future<void> sendTextMessage() async {
    String text = controller.text.trim();
    if (text.isEmpty) return;

    final uid = FirebaseAuth.instance.currentUser!.uid;

    var userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();

    await FirebaseFirestore.instance
        .collection("groups")
        .doc(widget.groupId)
        .collection("messages")
        .add({
      "type": "text",
      "text": text,
      "imageUrl": "",
      "senderId": uid,
      "senderName": userDoc["name"],
      "profilePic": userDoc.data()?["profilePic"] ?? "",
      "timestamp": Timestamp.now(),
    });

    controller.clear();
    _scrollToBottom();
  }

  Future<void> sendImageMessage() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    File file = File(picked.path);

    // Optional loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    String? imageUrl = await uploadToCloudinary(file);

    Navigator.pop(context);

    if (imageUrl == null) return;

    final uid = FirebaseAuth.instance.currentUser!.uid;

    var userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .get();

    await FirebaseFirestore.instance
        .collection("groups")
        .doc(widget.groupId)
        .collection("messages")
        .add({
      "type": "image",
      "text": "",
      "imageUrl": imageUrl,
      "senderId": uid,
      "senderName": userDoc["name"],
      "profilePic": userDoc.data()?["profilePic"] ?? "",
      "timestamp": Timestamp.now(),
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 200), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    String currentUid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text("Group Chat")),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("groups")
                  .doc(widget.groupId)
                  .collection("messages")
                  .orderBy("timestamp")
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var messages = snapshot.data!.docs;

                return ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data =
                    messages[index].data() as Map<String, dynamic>;

                    bool isMe =
                        data["senderId"] == currentUid;

                    return _buildMessage(data, isMe);
                  },
                );
              },
            ),
          ),

          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildMessage(Map<String, dynamic> data, bool isMe) {
    String type = data["type"] ?? "text";
    String senderName = data["senderName"] ?? "Unknown";
    String profilePic = data["profilePic"] ?? "";

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
        isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 👤 Profile pic (only for others)
          if (!isMe)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.grey.shade400,
                backgroundImage:
                profilePic.isNotEmpty ? NetworkImage(profilePic) : null,
                child: profilePic.isEmpty
                    ? const Icon(Icons.person, size: 16)
                    : null,
              ),
            ),


        //message bubble
        Flexible(
          fit: FlexFit.loose,
          child: IntrinsicWidth(
           child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.7,
              ),
              decoration: BoxDecoration(
                color: isMe ? Colors.indigo : Colors.grey.shade300,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(12),
                  topRight: const Radius.circular(12),
                  bottomLeft: Radius.circular(isMe ? 12 : 0),
                  bottomRight: Radius.circular(isMe ? 0 : 12),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Text(
                      senderName,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                  if (!isMe) const SizedBox(height: 4),

                  if (type == "text")
                    Text(
                      data["text"] ?? "",
                      style: TextStyle(
                        color: isMe ? Colors.white : Colors.black,
                      ),
                    ),

                  if (type == "image")
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                FullImageScreen(url: data["imageUrl"]),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          data["imageUrl"],
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),

                  const SizedBox(height: 6),

                  Align(
                    alignment: Alignment.bottomRight,
                    child: Text(
                      _formatTime(data["timestamp"]),
                      style: TextStyle(
                        fontSize: 10,
                        color: isMe ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  ),
                ],
              ),
           ),
          ),
        )
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.image),
            onPressed: sendImageMessage,
          ),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: "Message...",
                border: OutlineInputBorder(),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: sendTextMessage,
          ),
        ],
      ),
    );
  }

  String _formatTime(Timestamp timestamp) {
    DateTime t = timestamp.toDate();
    return "${t.hour}:${t.minute.toString().padLeft(2, '0')}";
  }
}

class FullImageScreen extends StatelessWidget {
  final String url;

  const FullImageScreen({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(child: Image.network(url)),
    );
  }
}