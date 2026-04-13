import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String photoURL;
  final String role;
  final bool isActive;
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.photoURL,
    required this.role,
    required this.isActive,
    required this.createdAt,
  });

  factory UserModel.fromFirestore(Map<String, dynamic> map, String docId) {
    final createdAtValue = map['createdAt'];
    return UserModel(
      uid: docId,
      name: (map['name'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      photoURL: (map['photoURL'] ?? '') as String,
      role: (map['role'] ?? 'student') as String,
      isActive: (map['isActive'] ?? true) as bool,
      createdAt: createdAtValue is Timestamp
          ? createdAtValue.toDate()
          : DateTime.tryParse(createdAtValue?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'photoURL': photoURL,
      'role': role,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

