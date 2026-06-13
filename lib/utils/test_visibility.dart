import 'package:cloud_firestore/cloud_firestore.dart';

const Duration kStudentTestFeedVisibilityWindow = Duration(days: 3);

DateTime? testScheduledAtFromData(Map<String, dynamic> data) {
  final scheduledAt = data['scheduledAt'];
  if (scheduledAt is Timestamp) {
    return scheduledAt.toDate();
  }
  return null;
}

bool shouldShowTestToStudent(
  Map<String, dynamic> data, {
  DateTime? now,
}) {
  if (data['status'] != 'published') {
    return false;
  }

  final scheduledAt = testScheduledAtFromData(data);
  if (scheduledAt == null) {
    return true;
  }

  final currentTime = now ?? DateTime.now();
  final visibleUntil = scheduledAt.add(kStudentTestFeedVisibilityWindow);
  return !currentTime.isAfter(visibleUntil);
}

