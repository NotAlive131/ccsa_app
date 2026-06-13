import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> createUserIfNotExists() async {
  final user = FirebaseAuth.instance.currentUser!;
  final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

  final doc = await docRef.get();

  if (!doc.exists) {
    await docRef.set({
      'name': 'New User',
      'semester': 0,
      'branch': 'Unknown',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}