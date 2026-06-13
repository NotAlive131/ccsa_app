import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class TeacherTimetableScreen extends StatelessWidget {
  const TeacherTimetableScreen({super.key});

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

  bool isCurrent(Map<String, dynamic> s) {
    final now = DateTime.now();

    if (s["startHour"] == null || s["endHour"] == null) return false;

    final start = DateTime(
      now.year,
      now.month,
      now.day,
      s["startHour"],
      s["startMinute"],
    );

    final end = DateTime(
      now.year,
      now.month,
      now.day,
      s["endHour"],
      s["endMinute"],
    );

    return now.isAfter(start) && now.isBefore(end);
  }

  @override
  Widget build(BuildContext context) {
    final teacherId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text("My Classes")),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collectionGroup("slots")
            .where("teacherId", isEqualTo: teacherId)
            .snapshots(),

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(child: Text("No classes assigned"));
          }

          List<Map<String, dynamic>> slots = docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final semesterId = doc.reference.parent.parent!.id;
            data["semesterId"] = semesterId;
            return data;
          }).toList();

          // sort
          slots.sort((a, b) {
            int d = (a["day"]).compareTo(b["day"]);
            if (d != 0) return d;

            int t1 = (a["startHour"] ?? 0) * 60 + (a["startMinute"] ?? 0);
            int t2 = (b["startHour"] ?? 0) * 60 + (b["startMinute"] ?? 0);
            return t1.compareTo(t2);
          });

          // group by day
          Map<int, List<Map<String, dynamic>>> grouped = {};
          for (var s in slots) {
            grouped.putIfAbsent(s["day"], () => []);
            grouped[s["day"]]!.add(s);
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: days.entries.map((entry) {
              final daySlots = grouped[entry.key] ?? [];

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

                  const SizedBox(height: 6),

                  if (daySlots.isEmpty)
                    const Text("No classes"),

                  ...daySlots.map((s) {
                    final current = isCurrent(s);

                    return Card(
                      color: current
                          ? Colors.green.withOpacity(0.2)
                          : null,
                      child: ListTile(
                        title: Text(s["subjectName"] ?? ""),
                        subtitle: Text(
                          "${formatTime(context, s["startHour"], s["startMinute"])} - "
                              "${formatTime(context, s["endHour"], s["endMinute"])}",
                        ),
                        trailing: Text(
                          s["semesterId"] ?? "",
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 12),
                ],
              );
            }).toList(),
          );
        },
      ),
    );
  }
}