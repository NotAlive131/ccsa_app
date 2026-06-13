import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StudentTimetableScreen extends StatelessWidget {
  final String semesterId;

  const StudentTimetableScreen({
    super.key,
    required this.semesterId,
  });

  final days = const {
    1: "Monday",
    2: "Tuesday",
    3: "Wednesday",
    4: "Thursday",
    5: "Friday",
  };

  String formatTime(BuildContext context, int? h, int? m) {
    if (h == null || m == null) return "--:--";
    return TimeOfDay(hour: h, minute: m).format(context);
  }

  bool isEmptySlot(Map<String, dynamic> s) {
    return s["subjectId"] == null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Timetable")),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("timetables")
            .doc(semesterId)
            .collection("slots")
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          List<Map<String, dynamic>> slots =
          docs.map((d) => d.data() as Map<String, dynamic>).toList();

          /// -------- GROUP BY DAY --------
          Map<int, List<Map<String, dynamic>>> grouped = {};
          for (var s in slots) {
            grouped.putIfAbsent(s["day"], () => []);
            grouped[s["day"]]!.add(s);
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: days.entries.map((entry) {
              final daySlots = grouped[entry.key] ?? [];

              /// -------- SORT BY TIME --------
              daySlots.sort((a, b) {
                int t1 =
                    (a["startHour"] ?? 0) * 60 + (a["startMinute"] ?? 0);
                int t2 =
                    (b["startHour"] ?? 0) * 60 + (b["startMinute"] ?? 0);
                return t1.compareTo(t2);
              });

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  SizedBox(
                    height: 110,
                    child: daySlots.isEmpty
                        ? const Center(child: Text("No classes"))
                        : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: daySlots.length,
                      itemBuilder: (_, i) {
                        final s = daySlots[i];
                        final empty = isEmptySlot(s);

                        return Container(
                          width: 200,
                          margin:
                          const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: empty
                                ? Colors.grey.shade200
                                : Colors.blue,
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              /// -------- TITLE --------
                              Text(
                                empty
                                    ? (s["type"] ?? "")
                                    : (s["subjectName"] ?? ""),
                                style: TextStyle(
                                  color: empty
                                      ? Colors.black54
                                      : Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),

                              const SizedBox(height: 4),

                              /// -------- TEACHER --------
                              if (!empty)
                                Text(
                                  s["teacherName"] ?? "",
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),

                              const Spacer(),

                              /// -------- TIME PILL --------
                              Container(
                                padding:
                                const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: empty
                                      ? Colors.grey.shade400
                                      : Colors.white,
                                  borderRadius:
                                  BorderRadius.circular(20),
                                ),
                                child: Text(
                                  "${formatTime(context, s["startHour"], s["startMinute"])} - "
                                      "${formatTime(context, s["endHour"], s["endMinute"])}",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: empty
                                        ? Colors.black87
                                        : Colors.blue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              );
            }).toList(),
          );
        },
      ),
    );
  }
}