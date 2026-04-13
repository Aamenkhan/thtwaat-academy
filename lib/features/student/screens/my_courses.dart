import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class MyCourses extends StatefulWidget {
  const MyCourses({super.key});

  @override
  State<MyCourses> createState() => _MyCoursesState();
}

class _MyCoursesState extends State<MyCourses> {
  final _search = TextEditingController();
  final _db = FirebaseFirestore.instance;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.video_library, color: Colors.red),
            tooltip: 'Our YouTube Channel',
            onPressed: () async {
              final Uri url = Uri.parse('https://youtube.com');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.blue),
            tooltip: 'Share App Link',
            onPressed: () async {
              final Uri url = Uri.parse('https://thtwaat.com/download-app');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search enrolled courses'),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _db.collection('enrollments').where('userId', isEqualTo: uid).snapshots(),
              builder: (_, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final enrollments = snap.data!.docs;
                if (enrollments.isEmpty) return const Center(child: Text('No enrolled courses yet.'));
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.72),
                  itemCount: enrollments.length,
                  itemBuilder: (_, i) {
                    final courseId = enrollments[i].data()['courseId']?.toString() ?? '';
                    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      future: _db.collection('courses').doc(courseId).get(),
                      builder: (_, cs) {
                        final c = cs.data?.data();
                        final title = c?['title']?.toString() ?? 'Course';
                        if (_search.text.trim().isNotEmpty && !title.toLowerCase().contains(_search.text.trim().toLowerCase())) {
                          return const SizedBox.shrink();
                        }
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: (c?['thumbnail'] ?? '').toString().isNotEmpty
                                        ? Image.network(c!['thumbnail'], fit: BoxFit.cover, width: double.infinity)
                                        : Container(color: Colors.grey.shade200, child: const Center(child: Icon(Icons.image))),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 6),
                                FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                                  future: _db.collection('progress').where('userId', isEqualTo: uid).where('courseId', isEqualTo: courseId).limit(1).get(),
                                  builder: (_, p) {
                                    final percent = p.data?.docs.isEmpty ?? true ? 0.0 : ((p.data!.docs.first.data()['percent'] ?? 0).toDouble());
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        LinearProgressIndicator(value: (percent / 100).clamp(0, 1)),
                                        const SizedBox(height: 4),
                                        Text('${percent.toStringAsFixed(0)}% completed', style: const TextStyle(fontSize: 12)),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () => context.go('/course-detail/$courseId'),
                                    child: const Text('Continue'),
                                  ),
                                ),
                              ],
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
        ],
      ),
    );
  }
}
