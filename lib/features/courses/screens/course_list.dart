import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../models/course_model.dart';
import '../../../services/course_service.dart';

class CourseList extends StatefulWidget {
  const CourseList({super.key});

  @override
  State<CourseList> createState() => _CourseListState();
}

class _CourseListState extends State<CourseList> {
  final _search = TextEditingController();
  String _category = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explore Courses')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.indigo.shade50, borderRadius: BorderRadius.circular(12)),
            child: const Text('Featured: New batches starting this week', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search courses'), onChanged: (_) => setState(() {}))),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: _category,
                  items: const ['All', 'Programming', 'Design', 'Business'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setState(() => _category = v ?? 'All'),
                )
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<CourseModel>>(
              stream: CourseService().getAllCourses(),
              builder: (_, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                var items = snap.data!.where((c) => c.isPublished).toList();
                if (_category != 'All') items = items.where((e) => e.category == _category).toList();
                if (_search.text.trim().isNotEmpty) {
                  items = items.where((e) => e.title.toLowerCase().contains(_search.text.trim().toLowerCase())).toList();
                }
                if (items.isEmpty) return const Center(child: Text('No published courses found'));
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.67, crossAxisSpacing: 10, mainAxisSpacing: 10),
                  itemCount: items.length,
                  itemBuilder: (_, i) => _CourseCard(course: items[i]),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  final CourseModel course;
  const _CourseCard({required this.course});

  @override
  Widget build(BuildContext context) {
    final effectivePrice = course.discountPrice > 0 ? course.discountPrice : course.price;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: InkWell(
              onTap: () => context.go(AppRoutes.courseDetailPath(course.courseId)),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: course.thumbnail.isEmpty ? Container(color: Colors.grey.shade300, width: double.infinity) : Image.network(course.thumbnail, fit: BoxFit.cover, width: double.infinity),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      future: FirebaseFirestore.instance.collectionGroup('lessons').where('courseId', isEqualTo: course.courseId).where('isFree', isEqualTo: true).limit(1).get(),
                      builder: (_, s) {
                        if ((s.data?.docs.isNotEmpty ?? false)) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: Colors.green.withOpacity(0.95), borderRadius: BorderRadius.circular(12)),
                            child: const Text('Free demo available', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(course.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(course.teacherName, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 4),
          if (effectivePrice == 0)
            const Text('FREE', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))
          else ...[
            if (course.discountPrice > 0)
              Text('Rs ${course.price.toStringAsFixed(0)}', style: const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.black45, fontSize: 12)),
            Text('Rs ${effectivePrice.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 6),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => context.go(AppRoutes.courseDetailPath(course.courseId)), child: const Text('View'))),
        ]),
      ),
    );
  }
}
