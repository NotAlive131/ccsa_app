import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'groups_screen.dart';
import 'student_assignments_screen.dart';
import 'student_timetable_screen.dart';
import 'student_attendance_screen.dart';
import 'announcement_list_screen.dart';
import 'student_tests_screen.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import '../utils/test_visibility.dart';

class StudentHome extends StatefulWidget {
  final bool forcePasswordChange;

  const StudentHome({super.key, this.forcePasswordChange = false});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  bool dialogShown = false;
  int navIndex = 0;

  @override
  void initState() {
    super.initState();

    if (widget.forcePasswordChange) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showPasswordDialog();
      });
    }
  }

  void _showPasswordDialog() {
    if (dialogShown) return;
    dialogShown = true;

    final controller = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Set New Password"),
              content: TextField(
                controller: controller,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: "New Password",
                ),
              ),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: isLoading
                        ? null
                        : () async {
                      final newPass = controller.text.trim();
                      if (newPass.length < 6) return;

                      setStateDialog(() => isLoading = true);

                      try {
                        final user =
                        FirebaseAuth.instance.currentUser!;

                        await user.updatePassword(newPass);

                        await FirebaseFirestore.instance
                            .collection("users")
                            .doc(user.uid)
                            .update({
                          "mustChangePassword": false,
                        });

                        await user.reload();

                        if (!mounted) return;
                        Navigator.pop(context);
                      } catch (e) {
                        setStateDialog(() => isLoading = false);

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Failed to update password"),
                          ),
                        );
                      }
                    },
                    child: isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text("Update"),
                  ),
                )
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data!.data() as Map<String, dynamic>;

            final name = data['name'] ?? "User";
            String rawSemester = data['semesterId']?.toString() ?? "0";
            String semester = rawSemester.replaceAll("sem", "");
            String branch = data['department'] ?? "BCA";
            final mustChange = data['mustChangePassword'] ?? false;

            if (mustChange && !dialogShown) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _showPasswordDialog();
              });
            }

            //Navigation switch
            if (navIndex == 1) return const GroupsScreen();
            if (navIndex == 2) {
              return StudentAssignmentsScreen(semesterId: data['semesterId']);
            }
            if (navIndex == 3) return const AnnouncementListScreen();

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  /// ================= HEADER =================
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Hello, $name",
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Semester $semester • $branch",
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: Colors.grey.shade200,
                            backgroundImage: (data['profilePic'] != null &&
                                data['profilePic']
                                    .toString()
                                    .isNotEmpty)
                                ? NetworkImage(data['profilePic'])
                                : null,
                            child: (data['profilePic'] == null ||
                                data['profilePic']
                                    .toString()
                                    .isEmpty)
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.logout),
                            onPressed: () async {
                              await FirebaseAuth.instance.signOut();
                            },
                          ),
                        ],
                      )
                    ],
                  ),

                  const SizedBox(height: 25),

                  /// ================= OVERVIEW =================
                  Row(
                    children: [
                      /// -------- ASSIGNMENTS --------
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection("assignments")
                              .where("semesterId", isEqualTo: data['semesterId'])
                              .snapshots(),
                          builder: (context, snap) {
                            if (!snap.hasData) {
                              return const InfoCard("Assignments", "...");
                            }

                            final now = DateTime.now();

                            final activeAssignments = snap.data!.docs.where((doc) {
                              final d = doc.data() as Map<String, dynamic>;

                              if (d["deadline"] == null) return false;

                              final deadline = (d["deadline"] as Timestamp).toDate();

                              return deadline.isAfter(now);
                            }).length;

                            return InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => StudentAssignmentsScreen(
                                      semesterId: data['semesterId'],
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: InfoCard(
                                "Assignments",
                                activeAssignments.toString(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),

                      /// -------- ATTENDANCE --------
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collectionGroup("records")
                              .snapshots(),
                          builder: (context, snap) {

                            if (!snap.hasData) {
                              return const InfoCard("Attendance", "...");
                            }

                            final docs = snap.data!.docs;

                            final regId = data['regId'];
                            final semesterId = data['semesterId'];

                            int present = 0;
                            int total = 0;

                            for (var doc in docs) {
                              final path = doc.reference.path;


                              if (!path.startsWith("attendance/$semesterId/")) continue;

                              if (doc.id != regId) continue;

                              total++;

                              if (doc["status"] == "present") {
                                present++;
                              }
                            }

                            final percent = total == 0
                                ? "0"
                                : ((present / total) * 100).toStringAsFixed(0);

                            return InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const StudentAttendanceScreen(),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: InfoCard("Attendance", "$percent%"),
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection("announcements")
                              .snapshots(),
                          builder: (context, snap) {
                            if (!snap.hasData) {
                              return const InfoCard("Notices", "...");
                            }

                            return InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AnnouncementListScreen(),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: InfoCard(
                                "Notices",
                                snap.data!.docs.length.toString(),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(width: 10),

                      /// -------- TESTS --------
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection("tests")
                              .where("semesterId", isEqualTo: data['semesterId'])
                              .snapshots(),
                          builder: (context, snap) {
                            if (!snap.hasData) {
                              return const InfoCard("Tests", "...");
                            }

                            final tests = snap.data!.docs.where((d) {
                              final test = d.data() as Map<String, dynamic>;
                              return shouldShowTestToStudent(test);
                            }).length;

                            return InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => StudentTestsScreen(
                                      semesterId: data['semesterId'],
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: InfoCard(
                                "Tests",
                                tests.toString(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),

                  /// ================= TODAY =================
                  _sectionTitle("Today's Schedule"),

                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("timetables")
                        .doc(data['semesterId'])
                        .collection("slots")
                        .where("day", isEqualTo: DateTime.now().weekday)
                        .snapshots(),
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final now = DateTime.now();
                      final nowMinutes = now.hour * 60 + now.minute;

                      List<Map<String, dynamic>> slots = snap.data!.docs
                          .map((d) => d.data() as Map<String, dynamic>)
                          .toList();

                      // sort by time
                      slots.sort((a, b) {
                        int t1 =
                            (a["startHour"] ?? 0) * 60 + (a["startMinute"] ?? 0);
                        int t2 =
                            (b["startHour"] ?? 0) * 60 + (b["startMinute"] ?? 0);
                        return t1.compareTo(t2);
                      });

                      Map<String, dynamic>? current;
                      Map<String, dynamic>? next;

                      for (int i = 0; i < slots.length; i++) {
                        final s = slots[i];

                        final start =
                            (s["startHour"] ?? 0) * 60 + (s["startMinute"] ?? 0);
                        final end =
                            (s["endHour"] ?? 0) * 60 + (s["endMinute"] ?? 0);

                        if (nowMinutes >= start && nowMinutes < end) {
                          current = s;
                          if (i + 1 < slots.length) {
                            next = slots[i + 1];
                          }
                          break;
                        }

                        if (start > nowMinutes) {
                          next ??= s;
                        }
                      }

                      String format(int? h, int? m) {
                        if (h == null || m == null) return "--:--";
                        return TimeOfDay(hour: h, minute: m).format(context);
                      }

                      if (current != null) {
                        return _simpleCard(
                          icon: Icons.play_circle_fill,
                          title: current["subjectName"] ?? current["type"] ?? "",
                          subtitle:
                          "Now • ${format(current["startHour"], current["startMinute"])} - "
                              "${format(current["endHour"], current["endMinute"])}",
                        );
                      }

                      if (next != null) {
                        return _simpleCard(
                          icon: Icons.schedule,
                          title: next["subjectName"] ?? next["type"] ?? "",
                          subtitle:
                          "Next • ${format(next["startHour"], next["startMinute"])}",
                        );
                      }

                      return _simpleCard(
                        icon: Icons.schedule,
                        title: "No classes today",
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  /// ================= TIMETABLE =================
                  _sectionTitle("Weekly Timetable"),
                  _simpleCard(
                    icon: Icons.calendar_view_week,
                    title: "View full timetable",
                    subtitle: "Open weekly schedule",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              StudentTimetableScreen(
                                semesterId: data['semesterId'],
                              ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  /// ================= TESTS =================
                  _sectionTitle("Tests"),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("tests")
                        .where("semesterId", isEqualTo: data['semesterId'])
                        .snapshots(),
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final published = snap.data!.docs.where((doc) {
                        final test = doc.data() as Map<String, dynamic>;
                        return shouldShowTestToStudent(test);
                      }).toList();

                      if (published.isEmpty) {
                        return _simpleCard(
                          icon: Icons.quiz_outlined,
                          title: "No tests published yet",
                          subtitle: "New class tests will appear here",
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => StudentTestsScreen(
                                  semesterId: data['semesterId'],
                                ),
                              ),
                            );
                          },
                        );
                      }

                      published.sort((a, b) {
                        final aTime =
                            (a["scheduledAt"] as Timestamp?)?.toDate();
                        final bTime =
                            (b["scheduledAt"] as Timestamp?)?.toDate();
                        if (aTime == null || bTime == null) return 0;
                        return aTime.compareTo(bTime);
                      });

                      final upcoming = published.first;
                      final upcomingData =
                          upcoming.data() as Map<String, dynamic>;
                      final scheduledAt =
                          (upcomingData["scheduledAt"] as Timestamp?)?.toDate();

                      return _simpleCard(
                        icon: Icons.quiz,
                        title: upcomingData["title"] ?? "Upcoming Test",
                        subtitle: scheduledAt == null
                            ? "Tap to view published tests"
                            : "Next on ${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}",
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StudentTestsScreen(
                                semesterId: data['semesterId'],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  /// ================= ANNOUNCEMENTS =================
                  _sectionTitle("Announcements"),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("announcements")
                        .orderBy("timestamp", descending: true)
                        .limit(3)
                        .snapshots(),
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snap.data!.docs;

                      if (docs.isEmpty) {
                        return _simpleCard(
                          icon: Icons.campaign_outlined,
                          title: "No announcements yet",
                          subtitle: "Check back later for updates",
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AnnouncementListScreen(),
                              ),
                            );
                          },
                        );
                      }

                      return Column(
                        children: [
                          ...docs.map((doc) {
                            final announcement =
                                doc.data() as Map<String, dynamic>;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _announcementPreviewCard(
                                title: announcement["title"] ?? "Announcement",
                                content: announcement["content"] ?? "",
                                sender: announcement["senderName"] ?? "",
                                timestamp: announcement["timestamp"],
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const AnnouncementListScreen(),
                                    ),
                                  );
                                },
                              ),
                            );
                          }),
                          _simpleCard(
                            icon: Icons.arrow_forward,
                            title: "View all announcements",
                            subtitle: "Open the full announcements feed",
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const AnnouncementListScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 25),
                ],
              ),
            );
          },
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
          selectedIndex: navIndex,
          onTabChange: (index) {
            setState(() => navIndex = index);
          },


          gap: 8,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          tabBackgroundColor: Theme.of(context).primaryColor,
          color: Colors.grey.shade600,
          activeColor: Colors.white,

          tabs: const [
            GButton(
              icon: Icons.home,
              text: "Home",
            ),
            GButton(
              icon: Icons.groups,
              text: "Groups",
            ),
            GButton(
              icon: Icons.assignment,
              text: "Assignments",
            ),
            GButton(
              icon: Icons.campaign,
              text: "Announcements",
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _simpleCard({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              blurRadius: 8,
              color: Colors.black.withOpacity(0.05),
            )
          ],
        ),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: const TextStyle(color: Colors.grey),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _announcementPreviewCard({
    required String title,
    required String content,
    required String sender,
    required Timestamp? timestamp,
    VoidCallback? onTap,
  }) {
    final trimmedContent = content.trim();
    final preview = trimmedContent.isEmpty
        ? "Tap to view details"
        : trimmedContent.length > 100
            ? "${trimmedContent.substring(0, 100)}..."
            : trimmedContent;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              blurRadius: 8,
              color: Colors.black.withOpacity(0.05),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.campaign_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              preview,
              style: const TextStyle(color: Colors.black87),
            ),
            const SizedBox(height: 10),
            Text(
              sender.isEmpty
                  ? _formatAnnouncementDate(timestamp)
                  : "$sender • ${_formatAnnouncementDate(timestamp)}",
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatAnnouncementDate(Timestamp? timestamp) {
    if (timestamp == null) return "Recently";

    final date = timestamp.toDate();
    return "${date.day}/${date.month}/${date.year}";
  }
}

/// ================= UI COMPONENTS =================

class InfoCard extends StatelessWidget {
  final String title;
  final String value;

  const InfoCard(this.title, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            blurRadius: 8,
            color: Colors.black.withOpacity(0.05),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  const ActionTile({
    super.key,
    required this.icon,
    required this.title,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              blurRadius: 8,
              color: Colors.black.withOpacity(0.05),
            )
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 10),
            Text(title),
          ],
        ),
      ),
    );
  }
}
