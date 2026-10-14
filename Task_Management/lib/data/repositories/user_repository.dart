import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import '../../core/enums/enums.dart';
import '../models/user_model.dart';

class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection(FirestoreConstants.users).doc(uid);

  Future<void> createProfile({
    required String uid,
    required String name,
    required String email,
  }) async {
    await _doc(uid).set(<String, dynamic>{
      FirestoreConstants.fName: name.trim(),
      FirestoreConstants.fEmail: email.trim(),
      FirestoreConstants.fRole: UserRole.member.value,
      FirestoreConstants.fCreatedAt: FieldValue.serverTimestamp(),
    });
  }

  Future<UserModel?> getProfile(String uid) async {
    final doc = await _doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromDoc(doc);
  }

  Stream<UserModel?> watchProfile(String uid) => _doc(
    uid,
  ).snapshots().map((doc) => doc.exists ? UserModel.fromDoc(doc) : null);
}
