import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'groups_screen.dart';
import 'teacher_assignment_screen.dart';
import 'auth_screen.dart';
import 'teacher_timetable_screen.dart';
import 'teacher_attendence_screen.dart';
import 'teacher_attendance_hub.dart';
import 'announcement_list_screen.dart';
import 'create_test_screen.dart';
import 'teacher_tests_screen.dart';

class TeacherHome extends StatefulWidget {
  const TeacherHome({super.key});

  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  int index = 0;

  // ================= LOGOUT =================
  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      appBar: AppBar(
        title: const Text("Teacher Panel"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          )
        ],
      ),

      body: SafeArea(
        child: IndexedStack(
          index: index,
          children: [
            _buildDashboard(user),
            const GroupsScreen(),
            const TeacherAttendanceHub(),
            const TeacherAssignmentScreen(),
          ],
        ),
      ),

      bottomNavigationBar: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              blurRadius: 20,
              offset: const Offset(0, 8),
              color: Colors.black.withOpacity(0.08),
            )
          ],
        ),
        child: GNav(
          selectedIndex: index,
          onTabChange: (i) => setState(() => index = i),
          gap: 8,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          tabBackgroundColor: Theme.of(context).primaryColor,
          color: Colors.grey.shade600,
          activeColor: Colors.white,
          tabs: const [
            GButton(icon: Icons.dashboard, text: "Dashboard"),
            GButton(icon: Icons.group, text: "Groups"),
            GButton(icon: Icons.fact_check, text: "Attendance"),
            GButton(icon: Icons.assignment, text: "Assignments"),
          ],
        ),
      ),
    );
  }

  // ================= DASHBOARD =================
  Widget _buildDashboard(User user) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get(),
      builder: (context, snapshot) {

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!.data() as Map<String, dynamic>;
        final name = data["name"] ?? "Teacher";
        final imageUrl = data["profilePic"];

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // HEADER
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.grey.shade200,
                    backgroundImage: (imageUrl != null &&
                        imageUrl.toString().startsWith("http"))
                        ? NetworkImage(imageUrl)
                        : null,
                    child: (imageUrl == null ||
                        !imageUrl.toString().startsWith("http"))
                        ? const Icon(Icons.person, size: 28)
                        : null,
                  ),

                  const SizedBox(width: 12),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Welcome back,",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 24),

              const Text(
                "Quick Actions",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 12),

              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                physics: const NeverScrollableScrollPhysics(),
                children: [

                  _actionCard(
                    icon: Icons.assignment,
                    title: "Assignments",
                    onTap: () => setState(() => index = 3),
                  ),

                  _actionCard(
                    icon: Icons.quiz,
                    title: "Tests",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TeacherTestsScreen(),
                        ),
                      );
                    },
                  ),

                  _actionCard(
                    icon: Icons.campaign,
                    title: "Announcements",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AnnouncementListScreen(),
                        ),
                      );
                    },
                  ),

                  _actionCard(
                    icon: Icons.group,
                    title: "Groups",
                    onTap: () => setState(() => index = 1),
                  ),

                  _actionCard(
                    icon: Icons.menu_book,
                    title: "Check Schedule",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TeacherTimetableScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 24),

              const Text(
                "Current Class",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 12),

              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection("timetable")
                    .doc(user.uid)
                    .collection(_getToday())
                    .snapshots(),
                builder: (context, snap) {

                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final now = TimeOfDay.now();
                  final nowMin = now.hour * 60 + now.minute;

                  Map<String, dynamic>? currentClass;

                  for (var doc in snap.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;

                    final startMin =
                        ((data["startHour"] ?? 0) * 60) + (data["startMinute"] ?? 0);

                    final endMin =
                        ((data["endHour"] ?? 0) * 60) + (data["endMinute"] ?? 0);

                    if (nowMin >= startMin && nowMin <= endMin) {
                      currentClass = data;
                      currentClass["slot"] = int.tryParse(doc.id) ?? 0;
                      break;
                    }
                  }

                  if (currentClass == null) {
                    return const Text("No ongoing class");
                  }

                  final subjectId = currentClass["subjectId"];
                  final semesterId = currentClass["semesterId"];
                  final slot = currentClass["slot"];

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Text(
                          subjectId ?? "Unknown Subject",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          semesterId ?? "",
                          style: TextStyle(color: Colors.grey[600]),
                        ),

                        const SizedBox(height: 12),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TeacherAttendanceScreen(
                                    initialSemester: semesterId,
                                    initialSubject: subjectId,
                                    initialSlot: slot,
                                  ),
                                ),
                              );
                            },
                            child: const Text("Take Attendance"),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 26),
              const Text(
                "Your Subjects",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 12),

              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection("subjects")
                    .where("teacherIds", arrayContains: user.uid)
                    .snapshots(),
                builder: (context, snap) {

                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snap.data!.docs;

                  if (docs.isEmpty) {
                    return const Text("No subjects assigned");
                  }

                  return Column(
                    children: docs.take(3).map((doc) {
                      return Container(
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
                        child: Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doc["name"],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  doc["semesterId"],
                                  style: TextStyle(
                                      color: Colors.grey[600]),
                                ),
                              ],
                            ),

                            IconButton(
                              icon: const Icon(Icons.arrow_forward),
                              onPressed: () {
                                setState(() => index = 1);
                              },
                            )
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                blurRadius: 10,
                color: Colors.black.withOpacity(0.05),
              )
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getToday() {
    final days = [
      "mon", "tue", "wed", "thu", "fri", "sat", "sun"
    ];
    return days[DateTime.now().weekday - 1];
  }
}
