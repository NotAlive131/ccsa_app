import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


class CreateAssignmentScreen extends StatefulWidget {
  const CreateAssignmentScreen({super.key});

  @override
  State<CreateAssignmentScreen> createState() => _CreateAssignmentScreenState();
}

class _CreateAssignmentScreenState extends State<CreateAssignmentScreen> {
  final titleController = TextEditingController();
  final descController = TextEditingController();

  DateTime? deadline;

  PlatformFile? pickedFile;
  File? file;

  String? selectedGroupId;
  String? selectedGroupName;

  bool loading = false;

  // ================= PICK FILE =================
  Future<void> pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null) {
      setState(() {
        pickedFile = result.files.first;
        file = File(pickedFile!.path!);
      });
    }
  }

  // ================= UPLOAD TO CLOUDINARY STORAGE =================
  Future<String?> uploadFile(String assignmentId) async {
    if (file == null) return null;

    try {
      final uri = Uri.parse(
        "https://api.cloudinary.com/v1_1/ddbjtq6aj/raw/upload",
      );

      final request = http.MultipartRequest('POST', uri);

      request.fields['upload_preset'] = 'ccsa_app';

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file!.path,
        ),
      );

      final response = await request.send();

      if (response.statusCode == 200) {
        final resData = json.decode(await response.stream.bytesToString());

        final url = resData['secure_url'];

        print("UPLOAD SUCCESS: $url");

        return url;
      } else {
        print("Upload failed: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("Upload error: $e");
      return null;
    }
  }
  // ================= CREATE ASSIGNMENT =================
  Future<void> createAssignment() async {
    if (titleController.text.isEmpty ||
        selectedGroupId == null ||
        deadline == null) return;

    setState(() => loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;

      final firestore = FirebaseFirestore.instance;


      final groupDoc = await firestore
          .collection("groups")
          .doc(selectedGroupId)
          .get();

      final groupData = groupDoc.data() as Map<String, dynamic>;

      final semesterId = groupData["semesterId"];


      final docRef = firestore
          .collection("assignments")
          .doc();

      String? fileUrl = await uploadFile(docRef.id);

      await docRef.set({
        "title": titleController.text.trim(),
        "description": descController.text.trim(),
        "groupId": selectedGroupId,
        "groupName": selectedGroupName,
        "semesterId": semesterId, //I hate my life
        "teacherId": user.uid,
        "deadline": Timestamp.fromDate(deadline!),
        "fileUrl": fileUrl,
        "createdAt": Timestamp.now(),
      });

      Navigator.pop(context);

    } catch (e) {
      print("Error: $e");
    }

    setState(() => loading = false);
  }
  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text("Create Assignment"),
        elevation: 0,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            //MAIN CARD
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 12,
                    color: Colors.black.withOpacity(0.05),
                  )
                ],
              ),
              child: Column(
                children: [

                  // TITLE
                  TextField(
                    controller: titleController,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(
                      hintText: "Assignment Title",
                      border: InputBorder.none,
                    ),
                  ),

                  const Divider(),

                  // DESCRIPTION
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: "Instructions (optional)",
                      border: InputBorder.none,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ===== GROUP SELECT =====
            _card(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection("groups")
                    .where("teacherIds", arrayContains: uid)
                    .snapshots(),
                builder: (context, snap) {

                  if (!snap.hasData) {
                    return const CircularProgressIndicator();
                  }

                  final groups = snap.data!.docs;

                  return DropdownButtonFormField<String>(
                    value: selectedGroupId,
                    isExpanded: true,
                    hint: const Text("Select Class / Group"),
                    items: groups.map((g) {
                      final subjectName = g["subjectName"]?.toString() ?? "Unnamed subject";
                      return DropdownMenuItem<String>(
                        value: g.id,
                        child: Text(
                          subjectName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      final g = groups.firstWhere((e) => e.id == val);
                      setState(() {
                        selectedGroupId = val;
                        selectedGroupName = g["subjectName"];
                      });
                    },
                    decoration: const InputDecoration(border: InputBorder.none),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // ===== DEADLINE =====
            _card(
              child: ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(
                  deadline == null
                      ? "Set Deadline"
                      : deadline.toString(),
                ),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100),
                  );

                  if (date == null) return;

                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );

                  if (time == null) return;

                  setState(() {
                    deadline = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      time.hour,
                      time.minute,
                    );
                  });
                },
              ),
            ),

            const SizedBox(height: 12),

            // ===== FILE ATTACH =====
            _card(
              child: ListTile(
                leading: const Icon(Icons.attach_file),
                title: Text(
                  pickedFile == null ? "Attach PDF" : pickedFile!.name,
                ),
                onTap: pickFile,
              ),
            ),

            const SizedBox(height: 24),

            // ===== CREATE BUTTON =====
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: loading ? null : createAssignment,
                child: loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Create Assignment"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===== CARD WRAPPER =====
  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            blurRadius: 10,
            color: Colors.black.withOpacity(0.05),
          )
        ],
      ),
      child: child,
    );
  }
}
