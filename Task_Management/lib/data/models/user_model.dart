import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import '../../core/enums/enums.dart';

class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final DateTime? createdAt;

  bool get isAdmin => role.isAdmin;

  bool canManage(String ownerId) => isAdmin || ownerId == uid;

  Map<String, dynamic> toMap() => <String, dynamic>{
    FirestoreConstants.fName: name,
    FirestoreConstants.fEmail: email,
    FirestoreConstants.fRole: role.value,
    FirestoreConstants.fCreatedAt: createdAt ?? FieldValue.serverTimestamp(),
  };

  factory UserModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserModel(
      uid: doc.id,
      name: data[FirestoreConstants.fName] as String? ?? '',
      email: data[FirestoreConstants.fEmail] as String? ?? '',
      role: UserRole.fromValue(data[FirestoreConstants.fRole] as String?),
      createdAt: _toDate(data[FirestoreConstants.fCreatedAt]),
    );
  }

  UserModel copyWith({String? name, String? email, UserRole? role}) =>
      UserModel(
        uid: uid,
        name: name ?? this.name,
        email: email ?? this.email,
        role: role ?? this.role,
        createdAt: createdAt,
      );
}

DateTime? _toDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
