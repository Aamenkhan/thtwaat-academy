import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/course_model.dart';
import '../../../services/course_service.dart';
import '../../admin/screens/manage_students.dart';
import 'create_course.dart';
import 'schedule_live_class.dart';

class TeacherDashboard extends ConsumerWidget {
  const TeacherDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final service = ref.read(courseServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Teacher Dashboard')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.school)),
              title: Text('Welcome, ${FirebaseAuth.instance.currentUser?.displayName ?? 'Teacher'}'),
              subtitle: const Text('Manage your courses and lessons'),
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<_TeacherStats>(
            future: _loadStats(uid),
            builder: (context, snapshot) {
              final s = snapshot.data ?? const _TeacherStats();
              if (!snapshot.hasData && snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ));
              }
              return Row(
                children: [
                  Expanded(child: _StatTile('My Courses', s.myCourses.toString())),
                  const SizedBox(width: 8),
                  Expanded(child: _StatTile('Total Students', s.students.toString())),
                  const SizedBox(width: 8),
                  Expanded(child: _StatTile('Live Classes', s.live.toString())),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          const Text('Quick Actions', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _ActionChip(
                icon: Icons.add_box,
                label: 'Create Course',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateCourse()),
                ),
              ),
              _ActionChip(
                icon: Icons.video_call,
                label: 'Schedule Live Class',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ScheduleLiveClass()),
                ),
              ),
              _ActionChip(
                icon: Icons.people,
                label: 'View Students',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ManageStudents()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('My Courses', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          StreamBuilder<List<CourseModel>>(
            stream: service.getCoursesByTeacher(uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                ));
              }
              final courses = snapshot.data ?? [];
              if (courses.isEmpty) {
                return const Card(child: ListTile(title: Text('No courses yet')));
              }
              return Column(
                children: courses.map((c) => Card(
                  child: ListTile(
                    title: Text(c.title),
                    subtitle: Text('${c.totalStudents} students • ${c.category}'),
                    trailing: Text(c.isPublished ? 'Published' : 'Draft'),
                  ),
                )).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<_TeacherStats> _loadStats(String teacherId) async {
    final db = FirebaseFirestore.instance;
    final courses = await db.collection('courses').where('teacherId', isEqualTo: teacherId).get();
    final courseIds = courses.docs.map((e) => e.id).toList();

    int students = 0;
    if (courseIds.isNotEmpty) {
      final enrollments = await db.collection('enrollments').where('courseId', whereIn: courseIds.take(10).toList()).get();
      students = enrollments.docs.length;
    }
    final live = await db
        .collection('liveClasses')
        .where('teacherId', isEqualTo: teacherId)
        .where('scheduledAt', isGreaterThan: Timestamp.fromDate(DateTime.now()))
        .get();
    return _TeacherStats(myCourses: courses.docs.length, students: students, live: live.docs.length);
  }
}

class _TeacherStats {
  final int myCourses;
  final int students;
  final int live;
  const _TeacherStats({this.myCourses = 0, this.students = 0, this.live = 0});
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  const _StatTile(this.label, this.value);
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
              Text(label, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  @override
  Widget build(BuildContext context) => ActionChip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        onPressed: onPressed,
      );
}

