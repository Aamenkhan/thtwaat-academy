import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../services/course_service.dart';
import '../../../services/payment_service.dart';

class PaymentScreen extends StatefulWidget {
  final String courseId;
  const PaymentScreen({super.key, required this.courseId});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _couponCtrl = TextEditingController();
  bool _loading = false;
  double _discount = 0;

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: CourseService().getCourseById(widget.courseId),
      builder: (_, snap) {
        if (!snap.hasData) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        final c = snap.data;
        if (c == null) return const Scaffold(body: Center(child: Text('Course not found')));

        final base = c.discountPrice > 0 ? c.discountPrice : c.price;
        final finalAmount = base - (base * (_discount / 100));

        return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance.collectionGroup('lessons').where('courseId', isEqualTo: c.courseId).get(),
          builder: (_, lessonSnap) {
            final totalLessons = lessonSnap.data?.docs.length ?? 0;
            final freeWatched = lessonSnap.data?.docs.where((e) => e.data()['isFree'] == true).length ?? 0;
            final unlockMore = (totalLessons - freeWatched).clamp(0, totalLessons);

            return Scaffold(
              appBar: AppBar(title: const Text('Payment')),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text('Order Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      leading: c.thumbnail.isEmpty ? const Icon(Icons.image) : Image.network(c.thumbnail, width: 56, fit: BoxFit.cover),
                      title: Text(c.title),
                      subtitle: Text('Original: Rs ${base.toStringAsFixed(0)}'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('You have watched $freeWatched free lessons, unlock $unlockMore more lessons'),
                  const SizedBox(height: 4),
                  const Text('Complete the course to unlock your certificate.'),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: TextField(controller: _couponCtrl, decoration: const InputDecoration(hintText: 'Coupon code'))),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _loading
                          ? null
                          : () async {
                              setState(() => _loading = true);
                              final d = await PaymentService().applyCoupon(_couponCtrl.text.trim(), c.courseId);
                              if (mounted) {
                                setState(() {
                                  _discount = d;
                                  _loading = false;
                                });
                              }
                            },
                      child: const Text('Apply'),
                    )
                  ]),
                  const SizedBox(height: 10),
                  Text('Coupon discount: ${_discount.toStringAsFixed(0)}%'),
                  const SizedBox(height: 6),
                  Text('Final amount: Rs ${finalAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: _loading
                        ? null
                        : () async {
                            setState(() => _loading = true);
                            try {
                              final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
                              final service = PaymentService();
                              final paymentId = await service.initiatePayment(c.courseId, finalAmount, uid);
                              await service.onPaymentSuccess(
                                paymentId: paymentId,
                                userId: uid,
                                courseId: c.courseId,
                                amount: finalAmount,
                                razorpayId: service.generateLocalRazorpayId(),
                                couponUsed: _couponCtrl.text.trim().toUpperCase(),
                              );
                              if (context.mounted) context.go('/payment-success', extra: {'courseId': c.courseId, 'courseName': c.title});
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Payment failed: $e')));
                              }
                            } finally {
                              if (mounted) setState(() => _loading = false);
                            }
                          },
                    child: _loading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Pay with Razorpay'),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }
}
