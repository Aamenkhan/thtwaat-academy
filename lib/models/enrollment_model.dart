import 'package:cloud_firestore/cloud_firestore.dart';

class EnrollmentModel {
  final String enrollmentId;
  final String userId;
  final String courseId;
  final String paymentId;
  final double amount;
  final DateTime enrolledAt;
  final String status;

  const EnrollmentModel({
    required this.enrollmentId,
    required this.userId,
    required this.courseId,
    required this.paymentId,
    required this.amount,
    required this.enrolledAt,
    required this.status,
  });

  factory EnrollmentModel.fromFirestore(Map<String, dynamic> map, String docId) {
    final dt = map['enrolledAt'];
    return EnrollmentModel(
      enrollmentId: docId,
      userId: (map['userId'] ?? '') as String,
      courseId: (map['courseId'] ?? '') as String,
      paymentId: (map['paymentId'] ?? '') as String,
      amount: (map['amount'] ?? 0).toDouble(),
      enrolledAt: dt is Timestamp
          ? dt.toDate()
          : DateTime.tryParse(dt?.toString() ?? '') ?? DateTime.now(),
      status: (map['status'] ?? 'active') as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'courseId': courseId,
      'paymentId': paymentId,
      'amount': amount,
      'enrolledAt': Timestamp.fromDate(enrolledAt),
      'status': status,
    };
  }
}
