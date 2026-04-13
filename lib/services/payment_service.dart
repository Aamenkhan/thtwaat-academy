import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../models/enrollment_model.dart';
import '../models/payment_model.dart';

final paymentServiceProvider = Provider<PaymentService>((ref) {
  final service = PaymentService();
  ref.onDispose(service.dispose);
  return service;
});

class PaymentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Razorpay _razorpay = Razorpay();

  void dispose() {
    _razorpay.clear();
  }

  Future<String> initiatePayment(String courseId, double amount, String userId) async {
    final paymentRef = _db.collection('payments').doc();
    await paymentRef.set({
      'userId': userId,
      'courseId': courseId,
      'razorpayId': '',
      'amount': amount,
      'status': 'pending',
      'couponUsed': '',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // In test mode, backend should create order_id. Here we keep minimal client-side setup.
    final options = {
      'key': 'rzp_test_1234567890abcd',
      'amount': (amount * 100).round(),
      'name': 'Thtwaat Academy',
      'description': 'Course Enrollment',
      'prefill': {'contact': '', 'email': ''},
      'notes': {
        'paymentDocId': paymentRef.id,
        'courseId': courseId,
        'userId': userId,
      },
      'theme': {'color': '#1A237E'}
    };

    // Caller should attach handlers before opening if needed.
    _razorpay.open(options);
    return paymentRef.id;
  }

  Future<bool> verifyPayment(String paymentId) async {
    final snap = await _db.collection('payments').doc(paymentId).get();
    if (!snap.exists) return false;
    final status = snap.data()?['status']?.toString() ?? 'pending';
    return status == 'success';
  }

  Future<double> applyCoupon(String code, String courseId) async {
    if (code.trim().isEmpty) return 0;
    final q = await _db
        .collection('coupons')
        .where('code', isEqualTo: code.trim().toUpperCase())
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();
    if (q.docs.isEmpty) return 0;
    final data = q.docs.first.data();
    final expiresAt = data['expiresAt'];
    final used = (data['usedCount'] ?? 0) as int;
    final max = (data['maxUses'] ?? 0) as int;
    final assignedCourse = data['courseId'] as String?;

    final expired = expiresAt is Timestamp && expiresAt.toDate().isBefore(DateTime.now());
    if (expired) return 0;
    if (max > 0 && used >= max) return 0;
    if (assignedCourse != null && assignedCourse.isNotEmpty && assignedCourse != courseId) {
      return 0;
    }

    return (data['discountPercent'] ?? 0).toDouble();
  }

  Future<void> savePayment(PaymentModel payment) async {
    await _db.collection('payments').doc(payment.paymentId).set(payment.toMap(), SetOptions(merge: true));
  }

  Stream<List<PaymentModel>> getPaymentsByUser(String userId) {
    return _db
        .collection('payments')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => PaymentModel.fromFirestore(d.data(), d.id)).toList());
  }

  Future<void> handleWebhook(Map<String, dynamic> payload) async {
    // Client-side placeholder: real webhook should be on secure backend.
    final paymentDocId = payload['paymentDocId']?.toString() ?? '';
    if (paymentDocId.isEmpty) return;
    await _db.collection('payments').doc(paymentDocId).update({
      'status': payload['status'] ?? 'pending',
      'razorpayId': payload['razorpayId'] ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> onPaymentSuccess({
    required String paymentId,
    required String userId,
    required String courseId,
    required double amount,
    required String razorpayId,
    String couponUsed = '',
  }) async {
    await _db.collection('payments').doc(paymentId).set({
      'userId': userId,
      'courseId': courseId,
      'razorpayId': razorpayId,
      'amount': amount,
      'status': 'success',
      'couponUsed': couponUsed,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final enrollmentId = _db.collection('enrollments').doc().id;
    final enrollment = EnrollmentModel(
      enrollmentId: enrollmentId,
      userId: userId,
      courseId: courseId,
      paymentId: paymentId,
      amount: amount,
      enrolledAt: DateTime.now(),
      status: 'active',
    );
    await _db.collection('enrollments').doc(enrollmentId).set(enrollment.toMap());
  }

  Future<String> onPaymentFailure({
    required String paymentId,
    required String message,
  }) async {
    await _db.collection('payments').doc(paymentId).set({
      'status': 'failed',
      'failureReason': message,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return message.isEmpty ? 'Payment failed. Please try again.' : message;
  }

  String generateLocalRazorpayId() {
    final r = Random();
    return 'rzp_local_${DateTime.now().millisecondsSinceEpoch}${r.nextInt(999)}';
  }
}
