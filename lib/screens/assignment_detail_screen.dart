import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'pdf_viewer_screen.dart';

class AssignmentDetailScreen extends StatefulWidget {
  final String assignmentId;
  final Map<String, dynamic> data;

  const AssignmentDetailScreen({
    super.key,
    required this.assignmentId,
    required this.data,
  });

  @override
  State<AssignmentDetailScreen> createState() =>
      _AssignmentDetailScreenState();
}

class _AssignmentDetailScreenState
    extends State<AssignmentDetailScreen> {

  Duration timeLeft = Duration.zero;
  Timer? timer;

  File? selectedFile;
  String? selectedFileName;
  bool uploading = false;
  double progress = 0;

  @override
  void initState() {
    super.initState();
    _updateTime();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateTime();
    });
  }

  void _updateTime() {
    final deadline =
    (widget.data["deadline"] as Timestamp).toDate();

    final now = DateTime.now();

    setState(() {
      timeLeft = deadline.difference(now);
      if (timeLeft.isNegative) timeLeft = Duration.zero;
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  // ================= PICK FILE =================
  Future<void> pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result == null) return;

    setState(() {
      selectedFile = File(result.files.single.path!);
      selectedFileName = result.files.single.name;
    });
  }

  // ================= UPLOAD =================

  Future<void> uploadAssignment() async {

    final deadline =
    (widget.data["deadline"] as Timestamp).toDate();

    if (DateTime.now().isAfter(deadline)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Deadline has passed")),
      );
      return;
    }

    if (selectedFile == null) return;

    try {
      setState(() {
        uploading = true;
        progress = 0;
      });

      final fileUrl = await uploadToCloudinaryWithProgress(
        selectedFile!.path,
            (p) => setState(() => progress = p),
      );

      final user = FirebaseAuth.instance.currentUser!;

      await FirebaseFirestore.instance
          .collection("assignments")
          .doc(widget.assignmentId)
          .collection("submissions")
          .doc(user.uid)
          .set({
        "studentId": user.uid,
        "fileUrl": fileUrl,
        "submittedAt": Timestamp.now(),
      });

      setState(() => uploading = false);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Assignment submitted")),
      );

    } catch (e) {
      setState(() => uploading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Upload failed: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: const Text("Assignment")),

      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get(),
        builder: (context, snap) {

          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final role = snap.data!["role"] ?? "";

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  widget.data["title"] ?? "Untitled",
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  widget.data["description"] ?? "",
                  style: TextStyle(color: Colors.grey[700]),
                ),

                const SizedBox(height: 20),

                /// TIMER
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.schedule, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        timeLeft.inSeconds == 0
                            ? "Deadline passed"
                            : _format(timeLeft),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                const SquigglyDivider(),
                const SizedBox(height: 16),

                /// TEACHER FILE
                if (widget.data["fileUrl"] != null &&
                    widget.data["fileUrl"].toString().startsWith("http"))
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PdfViewerScreen(url: widget.data["fileUrl"]),
                          ),
                        );
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(Icons.picture_as_pdf, color: Colors.red),
                            SizedBox(width: 10),
                            Text("View Attachment",
                                style: TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 16),

                /// STUDENT FILE PREVIEW
                if (selectedFile != null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.picture_as_pdf,
                                color: Colors.red),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                selectedFileName ?? "",
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 10),

                        if (uploading)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LinearProgressIndicator(value: progress),
                              const SizedBox(height: 6),
                              Text("${(progress.clamp(0.0, 1.0) * 100).toInt()}%"),
                            ],
                          ),
                      ],
                    ),
                  ),

                const SizedBox(height: 24),

                if (role == "teacher") _teacherSection(),
                if (role == "student") _studentSection(),
              ],
            ),
          );
        },
      ),
    );
  }

  // ================= TEACHER =================
  Widget _teacherSection() {
    final groupId = widget.data["groupId"];

    if (groupId == null) {
      return const Text("Missing group reference");
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection("groups")
          .doc(groupId)
          .get(),
      builder: (context, groupSnap) {

        if (!groupSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final groupData =
        groupSnap.data!.data() as Map<String, dynamic>?;

        if (groupData == null) {
          return const Text("Group not found");
        }

        final semesterId = groupData["semesterId"] ?? "";

        if (semesterId.isEmpty) {
          return const Text("Invalid semester data");
        }

        return _buildSubmissionList(semesterId);
      },
    );
  }

  Widget _buildSubmissionList(String semesterId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        const Text(
          "Submissions",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 12),

        FutureBuilder(
          future: Future.wait([

            FirebaseFirestore.instance
                .collection("users")
                .where("role", isEqualTo: "student")
                .where("semesterId", isEqualTo: semesterId)
                .get(),

            FirebaseFirestore.instance
                .collection("assignments")
                .doc(widget.assignmentId)
                .collection("submissions")
                .get(),
          ]),
          builder: (context, snap) {

            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final studentDocs =
                (snap.data![0] as QuerySnapshot).docs;

            final submissionDocs =
                (snap.data![1] as QuerySnapshot).docs;


            Map<String, Map<String, dynamic>> submissionMap = {};
            for (var doc in submissionDocs) {
              submissionMap[doc.id] =
              doc.data() as Map<String, dynamic>;
            }

            final total = studentDocs.length;
            final submitted = submissionMap.length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  "$submitted / $total submitted",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: studentDocs.map((doc) {

                      final name = doc["name"] ?? "[Unknown]";

                      final submission = submissionMap[doc.id];
                      final isSubmitted = submission != null;
                      final rawUrl = submission?["fileUrl"];

                      String? fileUrl;

                      if (rawUrl is String) {
                        fileUrl = rawUrl;
                      } else if (rawUrl is Map) {
                        fileUrl = rawUrl["url"];
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSubmitted
                              ? Colors.green.withOpacity(0.08)
                              : Colors.red.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            /// HEADER ROW
                            Row(
                              children: [
                                Icon(
                                  isSubmitted
                                      ? Icons.check_circle
                                      : Icons.cancel,
                                  size: 18,
                                  color: isSubmitted
                                      ? Colors.green
                                      : Colors.red,
                                ),
                                const SizedBox(width: 10),
                                Expanded(child: Text(name)),
                                Text(
                                  isSubmitted
                                      ? "Submitted"
                                      : "Pending",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isSubmitted
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                              ],
                            ),

                            /// ACTIONS (only if submitted)
                            if (isSubmitted && fileUrl != null && fileUrl.isNotEmpty) ...[
                              const SizedBox(height: 8),

                              Row(
                                children: [

                                  /// OPEN
                                  TextButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              PdfViewerScreen(url: fileUrl!),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.open_in_new, size: 18),
                                    label: const Text("Open"),
                                  ),

                                  const SizedBox(width: 8),

                                  /// DOWNLOAD
                                  TextButton.icon(
                                    onPressed: () {
                                      downloadFile(fileUrl!);
                                    },
                                    icon: const Icon(Icons.download, size: 18),
                                    label: const Text("Download"),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  /// DOWNLOAD
  Future<void> downloadFile(String url) async {
    try {
      final response = await http.get(Uri.parse(url));

      final dir = Directory('/storage/emulated/0/Download');
      final fileName =
          "assignment_${DateTime.now().millisecondsSinceEpoch}.pdf";

      final file = File("${dir.path}/$fileName");

      await file.writeAsBytes(response.bodyBytes);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Saved to Downloads/$fileName")),
      );

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Download failed: $e")),
      );
    }
  }

  // ================= STUDENT =================
  Widget _studentSection() {
    final user = FirebaseAuth.instance.currentUser!;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection("assignments")
          .doc(widget.assignmentId)
          .collection("submissions")
          .doc(user.uid)
          .snapshots(),
      builder: (context, snap) {

        final hasSubmitted = snap.hasData && snap.data!.exists;

        final disabled = timeLeft.inSeconds == 0;

        if (!hasSubmitted) {
          /// ===== FIRST SUBMISSION =====
          return SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: disabled
                  ? null
                  : selectedFile == null
                  ? pickFile
                  : uploading
                  ? null
                  : uploadAssignment,
              child: Text(
                disabled
                    ? "Deadline Passed"
                    : selectedFile == null
                    ? "Select PDF"
                    : uploading
                    ? "Uploading..."
                    : "Submit Assignment",
              ),
            ),
          );
        }

        /// ===== ALREADY SUBMITTED =====
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text(
              "Submission",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 10),
                  Text("You have submitted this assignment"),
                ],
              ),
            ),

            const SizedBox(height: 16),

            /// Replace button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: uploading
                    ? null
                    : selectedFile == null
                    ? pickFile
                    : replaceSubmission,
                child: Text(
                  selectedFile == null
                      ? "Edit Submission"
                      : uploading
                      ? "Replacing..."
                      : "Replace Submission",
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> replaceSubmission() async {

    final deadline =
    (widget.data["deadline"] as Timestamp).toDate();

    if (DateTime.now().isAfter(deadline)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Cannot modify after deadline")),
      );
      return;
    }

    if (selectedFile == null) return;

    final user = FirebaseAuth.instance.currentUser!;

    final submissionRef = FirebaseFirestore.instance
        .collection("assignments")
        .doc(widget.assignmentId)
        .collection("submissions")
        .doc(user.uid);

    try {
      setState(() {
        uploading = true;
        progress = 0;
      });

      //Storing oldDoc for fucking annihilation
      final oldDoc = await submissionRef.get();
      final oldPublicId = oldDoc.data()?["publicId"];


      if (oldPublicId != null) {
        await deleteFromCloudinary(oldPublicId);
      }

      final result = await uploadToCloudinaryWithProgress(
        selectedFile!.path,
            (p) => setState(() => progress = p),
      );

      await submissionRef.set({
        "studentId": user.uid,
        "fileUrl": result["url"],
        "publicId": result["publicId"],
        "submittedAt": Timestamp.now(),
      });

      setState(() => uploading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Submission replaced")),
      );

    } catch (e) {
      setState(() => uploading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Replace failed: $e")),
      );
    }
  }

  Future<void> deleteFromCloudinary(String publicId) async {
    final url = Uri.parse(
        "https://api.cloudinary.com/v1_1/ddbjtq6aj/image/destroy");

    await http.post(url, body: {
      "public_id": publicId,
      "upload_preset": "ccsa_app",
    });
  }

  String _format(Duration d) {
    return "${d.inHours}h ${d.inMinutes % 60}m ${d.inSeconds % 60}s";
  }

  Future<Map<String, String>> uploadToCloudinaryWithProgress(
      String filePath,
      Function(double) onProgress,
      ) async {
    final url = Uri.parse(
        "https://api.cloudinary.com/v1_1/ddbjtq6aj/auto/upload");

    final request = http.MultipartRequest("POST", url);
    request.fields['upload_preset'] = "ccsa_app";

    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final response = await request.send();

    final total = response.contentLength ?? 1;
    int received = 0;
    final bytes = <int>[];

    await for (var chunk in response.stream) {
      bytes.addAll(chunk);
      received += chunk.length;

      double progress = (received / total).clamp(0.0, 1.0);
      onProgress(progress);
    }

    final data = json.decode(utf8.decode(bytes));

    return {
      "url": data["secure_url"],
      "publicId": data["public_id"],
    };
  }
}

// ================= SQUIGGLY =================
class SquigglyDivider extends StatelessWidget {
  const SquigglyDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      width: double.infinity,
      child: CustomPaint(
        painter: _SineWavePainter(Colors.purpleAccent),
      ),
    );
  }
}

class _SineWavePainter extends CustomPainter {
  final Color color;

  _SineWavePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.6)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();

    double amplitude = size.height / 3;
    double frequency = 2 * pi / 40;

    path.moveTo(0, size.height / 2);

    for (double x = 0; x <= size.width; x++) {
      double y = size.height / 2 + amplitude * sin(x * frequency);
      path.lineTo(x, y);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}