import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentModel {
  final String paymentId;
  final String userId;
  final String courseId;
  final String razorpayId;
  final double amount;
  final String status;
  final String couponUsed;
  final DateTime createdAt;

  const PaymentModel({
    required this.paymentId,
    required this.userId,
    required this.courseId,
    required this.razorpayId,
    required this.amount,
    required this.status,
    required this.couponUsed,
    required this.createdAt,
  });

  factory PaymentModel.fromFirestore(Map<String, dynamic> map, String docId) {
    final dt = map['createdAt'];
    return PaymentModel(
      paymentId: docId,
      userId: (map['userId'] ?? '') as String,
      courseId: (map['courseId'] ?? '') as String,
      razorpayId: (map['razorpayId'] ?? '') as String,
      amount: (map['amount'] ?? 0).toDouble(),
      status: (map['status'] ?? 'pending') as String,
      couponUsed: (map['couponUsed'] ?? '') as String,
      createdAt: dt is Timestamp
          ? dt.toDate()
          : DateTime.tryParse(dt?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'courseId': courseId,
      'razorpayId': razorpayId,
      'amount': amount,
      'status': status,
      'couponUsed': couponUsed,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
