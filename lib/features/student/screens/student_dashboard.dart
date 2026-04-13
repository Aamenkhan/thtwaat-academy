import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_routes.dart';
import 'my_courses.dart';
import 'my_certificates.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _tab = 0;
  final _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Student Home')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (v) {
          setState(() => _tab = 0);
          if (v == 1) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const MyCourses()));
          } else if (v == 2) {
            context.push(AppRoutes.liveClasses);
          } else if (v == 3) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const MyCertificates()));
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'My Courses'),
          NavigationDestination(icon: Icon(Icons.live_tv), label: 'Live Classes'),
          NavigationDestination(icon: Icon(Icons.workspace_premium), label: 'Certificates'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              title: Text('Welcome, ${FirebaseAuth.instance.currentUser?.displayName ?? 'Student'}'),
              subtitle: const Text('Keep your learning streak active today.'),
              leading: const CircleAvatar(child: Icon(Icons.school)),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Try for free', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          SizedBox(
            height: 180,
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _db.collection('courses').where('isPublished', isEqualTo: true).limit(20).snapshots(),
              builder: (_, snap) {
                if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final courses = snap.data!.docs;
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: courses.length,
                  itemBuilder: (_, i) {
                    final c = courses[i].data();
                    final courseId = courses[i].id;
                    return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      future: _db.collectionGroup('lessons').where('courseId', isEqualTo: courseId).where('isFree', isEqualTo: true).get(),
                      builder: (_, f) {
                        final freeCount = f.data?.docs.length ?? 0;
                        if (freeCount == 0) return const SizedBox.shrink();
                        return InkWell(
                          onTap: () => context.go(AppRoutes.courseDetailPath(courseId)),
                          child: Container(
                            width: 240,
                            margin: const EdgeInsets.only(right: 10),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: (c['thumbnail'] ?? '').toString().isEmpty
                                            ? Container(color: Colors.grey.shade300)
                                            : Image.network(c['thumbnail'], fit: BoxFit.cover, width: double.infinity),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(c['title']?.toString() ?? 'Course', maxLines: 1, overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.green.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text('$freeCount free lessons', style: const TextStyle(color: Colors.green, fontSize: 12)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          const Text('My Enrolled Courses', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          SizedBox(
            height: 170,
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _db.collection('enrollments').where('userId', isEqualTo: uid).snapshots(),
              builder: (_, snap) {
                if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snap.data!.docs;
                if (docs.isEmpty) return const Center(child: Text('No enrollments yet'));
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: docs.length,
                  itemBuilder: (_, i) => FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    future: _db.collection('courses').doc(docs[i].data()['courseId']).get(),
                    builder: (_, cs) {
                      final c = cs.data?.data();
                      return Container(
                        width: 240,
                        margin: const EdgeInsets.only(right: 10),
                        child: Card(
                          child: ListTile(
                            title: Text(c?['title']?.toString() ?? 'Course'),
                            subtitle: Text(c?['teacherName']?.toString() ?? ''),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(AppRoutes.courses),
        label: const Text('Browse Courses'),
        icon: const Icon(Icons.explore),
      ),
    );
  }
}
