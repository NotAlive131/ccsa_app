import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get userId => _auth.currentUser!.uid;

  // USER DATA
  Future<Map<String, dynamic>> getUserData() async {
    final doc = await _db.collection('users').doc(userId).get();
    return doc.data()!;
  }

  // ASSIGNMENTS COUNT
  Future<int> getPendingAssignments() async {
    final snapshot = await _db
        .collection('assignments')
        .where('userId', isEqualTo: userId)
        .get();

    return snapshot.docs.length;
  }

  // ATTENDANCE
  Future<int> getAttendance() async {
    final doc = await _db.collection('attendance').doc(userId).get();
    return doc.data()?['percentage'] ?? 0;
  }

  // NOTICES COUNT
  Future<int> getNotices() async {
    final snapshot = await _db.collection('notices').get();
    return snapshot.docs.length;
  }
}