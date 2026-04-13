import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PaymentSuccess extends StatelessWidget {
  const PaymentSuccess({super.key});

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    final data = extra is Map<String, dynamic> ? extra : <String, dynamic>{};
    final courseName = data['courseName']?.toString() ?? 'Your course';
    final courseId = data['courseId']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Success')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, size: 90, color: Colors.green),
              const SizedBox(height: 12),
              const Text('Enrollment Confirmed!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(courseName, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.go('/course-detail/$courseId'),
                  child: const Text('Go to Course'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Receipt downloaded (demo).')));
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('Download Receipt'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
