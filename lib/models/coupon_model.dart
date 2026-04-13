import 'package:cloud_firestore/cloud_firestore.dart';

class CouponModel {
  final String code;
  final String couponId;
  final double discountPercent;
  final int maxUses;
  final int usedCount;
  final DateTime expiresAt;
  final String? courseId;
  final bool isActive;

  const CouponModel({
    required this.code,
    required this.couponId,
    required this.discountPercent,
    required this.maxUses,
    required this.usedCount,
    required this.expiresAt,
    this.courseId,
    required this.isActive,
  });

  factory CouponModel.fromFirestore(Map<String, dynamic> map, String docId) {
    final exp = map['expiresAt'];
    return CouponModel(
      code: (map['code'] ?? '') as String,
      couponId: docId,
      discountPercent: (map['discountPercent'] ?? 0).toDouble(),
      maxUses: (map['maxUses'] ?? 0) as int,
      usedCount: (map['usedCount'] ?? 0) as int,
      expiresAt: exp is Timestamp
          ? exp.toDate()
          : DateTime.tryParse(exp?.toString() ?? '') ?? DateTime.now(),
      courseId: map['courseId'] as String?,
      isActive: (map['isActive'] ?? true) as bool,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'discountPercent': discountPercent,
      'maxUses': maxUses,
      'usedCount': usedCount,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'courseId': courseId,
      'isActive': isActive,
    };
  }
}
