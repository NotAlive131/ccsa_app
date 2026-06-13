import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'assignment_detail_screen.dart';

class StudentAssignmentsScreen extends StatefulWidget {
  final String semesterId;

  const StudentAssignmentsScreen({super.key, required this.semesterId});

  @override
  State<StudentAssignmentsScreen> createState() =>
      _StudentAssignmentsScreenState();
}

class _StudentAssignmentsScreenState extends State<StudentAssignmentsScreen> {
  late final String userId;
  late final Future<Set<String>> submittedFuture;

  @override
  void initState() {
    super.initState();
    userId = FirebaseAuth.instance.currentUser!.uid;

    /// cache this so it DOES NOT re-run on every rebuild
    submittedFuture = _getSubmittedAssignments(userId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Assignments")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("assignments")
            .where("semesterId", isEqualTo: widget.semesterId)
            .snapshots(), // ❗ removed orderBy (critical fix)
        builder: (context, snap) {
          /// ✅ SHOW REAL ERRORS (fixes infinite loading illusion)
          if (snap.hasError) {
            return Center(
              child: Text("Error: ${snap.error}"),
            );
          }

          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text("No assignments"));
          }

          /// ✅ SAFE LOCAL SORT (replaces orderBy)
          docs.sort((a, b) {
            final da =
            (a.data() as Map<String, dynamic>)["deadline"];
            final db =
            (b.data() as Map<String, dynamic>)["deadline"];

            if (da is Timestamp && db is Timestamp) {
              return da.compareTo(db);
            }
            return 0;
          });

          return FutureBuilder<Set<String>>(
            future: submittedFuture,
            builder: (context, subSnap) {
              if (subSnap.hasError) {
                return Center(
                  child: Text("Error: ${subSnap.error}"),
                );
              }

              if (subSnap.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator());
              }

              final submittedIds = subSnap.data ?? {};

              final Map<String, List<QueryDocumentSnapshot>>
              grouped = {};
              final Set<String> groupIds = {};

              for (var d in docs) {
                final data =
                d.data() as Map<String, dynamic>;

                final gid = data["groupId"];

                /// ✅ skip broken docs safely
                if (gid == null || gid is! String) continue;

                groupIds.add(gid);
                grouped.putIfAbsent(gid, () => []);
                grouped[gid]!.add(d);
              }

              /// ✅ prevent whereIn crash
              if (groupIds.isEmpty) {
                return const Center(
                    child: Text("No valid group data"));
              }

              return FutureBuilder<Map<String, String>>(
                future:
                _fetchGroupNames(groupIds.toList()),
                builder: (context, groupSnap) {
                  if (groupSnap.hasError) {
                    return Center(
                      child: Text("Error: ${groupSnap.error}"),
                    );
                  }

                  if (groupSnap.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator());
                  }

                  final groupNames = groupSnap.data ?? {};

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: grouped.entries.map((entry) {
                      final groupId = entry.key;
                      final assignments = entry.value;

                      final subjectName =
                          groupNames[groupId] ??
                              "Unnamed";

                      return Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            subjectName.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight:
                              FontWeight.bold,
                              color: Colors.indigo,
                            ),
                          ),
                          const SizedBox(height: 10),

                          ...assignments.map((doc) {
                            final data =
                            doc.data()
                            as Map<String, dynamic>;

                            final title =
                                data["title"] ?? "";
                            final desc =
                                data["description"] ??
                                    "";
                            final deadline =
                            data["deadline"];

                            final isSubmitted =
                            submittedIds
                                .contains(doc.id);

                            DateTime? d;
                            bool isOverdue = false;
                            String dueText = "";

                            if (deadline is Timestamp) {
                              d = deadline.toDate();
                              dueText =
                              "${d.day}/${d.month}/${d.year}";
                              isOverdue = d.isBefore(
                                  DateTime.now());
                            }

                            return Container(
                              margin:
                              const EdgeInsets.only(
                                  bottom: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                BorderRadius
                                    .circular(14),
                                border: Border.all(
                                  color: isSubmitted
                                      ? Colors.green
                                      .shade200
                                      : isOverdue
                                      ? Colors.red
                                      .shade200
                                      : Colors.grey
                                      .shade200,
                                ),
                              ),
                              child: ListTile(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          AssignmentDetailScreen(
                                            assignmentId:
                                            doc.id,
                                            data: data,
                                          ),
                                    ),
                                  );
                                },
                                title: Text(title),
                                subtitle: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment
                                      .start,
                                  children: [
                                    if (desc.isNotEmpty)
                                      Text(
                                        desc,
                                        maxLines: 2,
                                        overflow:
                                        TextOverflow
                                            .ellipsis,
                                      ),
                                    if (dueText.isNotEmpty)
                                      Text(
                                          "Due: $dueText"),
                                    const SizedBox(
                                        height: 4),
                                    Text(
                                      isSubmitted
                                          ? "SUBMITTED"
                                          : isOverdue
                                          ? "OVERDUE"
                                          : "PENDING",
                                      style: TextStyle(
                                        color: isSubmitted
                                            ? Colors.green
                                            : isOverdue
                                            ? Colors
                                            .red
                                            : Colors
                                            .orange,
                                        fontSize: 11,
                                        fontWeight:
                                        FontWeight
                                            .bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),

                          const SizedBox(height: 20),
                        ],
                      );
                    }).toList(),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<Set<String>> _getSubmittedAssignments(String uid) async {
    final snap = await FirebaseFirestore.instance
        .collectionGroup("submissions")
        .where("studentId", isEqualTo: uid)
        .get();

    return snap.docs
        .map((doc) =>
    doc.reference.parent.parent?.id)
        .whereType<String>()
        .toSet();
  }

  Future<Map<String, String>> _fetchGroupNames(List<String> ids) async {
    if (ids.isEmpty) return {};

    Map<String, String> result = {};

    for (int i = 0; i < ids.length; i += 10) {
      final chunk = ids.sublist(
          i, i + 10 > ids.length ? ids.length : i + 10);

      final snap = await FirebaseFirestore.instance
          .collection("groups")
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      for (var doc in snap.docs) {
        result[doc.id] =
            doc.data()["subjectName"] ?? "Unnamed";
      }
    }

    return result;
  }
}