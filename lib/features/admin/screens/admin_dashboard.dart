import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import 'manage_courses.dart';
import 'manage_payments.dart';
import 'manage_students.dart';
import 'manage_teachers.dart';

class AdminDashboard extends ConsumerStatefulWidget {
  const AdminDashboard({super.key});

  @override
  ConsumerState<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboard> {
  int _index = 0;
  final _db = FirebaseFirestore.instance;

  Future<Map<String, num>> _loadStats() async {
    final coursesF = _db.collection('courses').get();
    final studentsF = _db.collection('users').where('role', isEqualTo: 'student').get();
    final teachersF = _db.collection('users').where('role', isEqualTo: 'teacher').get();
    final paymentsF =
        _db.collection('payments').where('status', isEqualTo: 'success').get();
    final result = await Future.wait([coursesF, studentsF, teachersF, paymentsF]);

    final revenue = result[3].docs.fold<double>(
      0,
      (sum, doc) => sum + ((doc.data()['amount'] ?? 0).toDouble()),
    );
    return {
      'courses': result[0].docs.length,
      'students': result[1].docs.length,
      'teachers': result[2].docs.length,
      'revenue': revenue,
    };
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs ');
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Dashboard')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (v) => setState(() => _index = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'Courses'),
          NavigationDestination(icon: Icon(Icons.badge), label: 'Teachers'),
          NavigationDestination(icon: Icon(Icons.groups), label: 'Students'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.primary,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Welcome, Admin',
                      style: TextStyle(
                          color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Manage courses, users and revenue from one place.',
                      style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          FutureBuilder<Map<String, num>>(
            future: _loadStats(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ));
              }
              if (snapshot.hasError) {
                return const Text('Failed to load stats');
              }
              final stats = snapshot.data!;
              return GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.35,
                children: [
                  _StatCard(title: 'Total Courses', value: '${stats['courses']?.toInt() ?? 0}', icon: Icons.menu_book),
                  _StatCard(title: 'Total Students', value: '${stats['students']?.toInt() ?? 0}', icon: Icons.school),
                  _StatCard(title: 'Total Teachers', value: '${stats['teachers']?.toInt() ?? 0}', icon: Icons.badge),
                  _StatCard(title: 'Total Revenue', value: currency.format(stats['revenue'] ?? 0), icon: Icons.payments),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          _SectionTitle('Recent Enrollments'),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _db
                .collection('enrollments')
                .orderBy('createdAt', descending: true)
                .limit(6)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Card(child: ListTile(title: Text('No enrollments yet')));
              }
              return Column(
                children: snapshot.data!.docs.map((e) {
                  final data = e.data();
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(data['studentName']?.toString() ?? 'Student'),
                      subtitle: Text(data['courseTitle']?.toString() ?? 'Course'),
                      trailing: Text(
                        _date(data['createdAt']),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 16),
          _SectionTitle('Quick Actions'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _QuickAction(
                label: 'Add Teacher',
                icon: Icons.person_add,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ManageTeachers()),
                ),
              ),
              _QuickAction(
                label: 'View All Courses',
                icon: Icons.menu_book,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ManageCourses()),
                ),
              ),
              _QuickAction(
                label: 'View Payments',
                icon: Icons.payments,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ManagePayments()),
                ),
              ),
              _QuickAction(
                label: 'Send Notification',
                icon: Icons.notifications_active,
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Notification composer coming soon')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _date(dynamic value) {
    if (value is Timestamp) return DateFormat('dd MMM').format(value.toDate());
    return '-';
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      );
}

class _QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });
  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      );
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  const _StatCard({required this.title, required this.value, required this.icon});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary),
            const Spacer(),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text(title, style: const TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

