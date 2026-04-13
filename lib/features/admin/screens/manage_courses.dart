import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../models/course_model.dart';
import '../../../services/course_service.dart';
import '../../teacher/screens/create_course.dart';

class ManageCourses extends ConsumerStatefulWidget {
  const ManageCourses({super.key});

  @override
  ConsumerState<ManageCourses> createState() => _ManageCoursesState();
}

class _ManageCoursesState extends ConsumerState<ManageCourses> {
  final _searchCtrl = TextEditingController();
  String _status = 'all';
  String _category = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.read(courseServiceProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Courses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CreateCourse()),
        ),
        label: const Text('Add Course'),
        icon: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Search by title or teacher',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _category,
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All Categories')),
                          DropdownMenuItem(value: 'Programming', child: Text('Programming')),
                          DropdownMenuItem(value: 'Design', child: Text('Design')),
                          DropdownMenuItem(value: 'Business', child: Text('Business')),
                        ],
                        onChanged: (v) => setState(() => _category = v ?? 'all'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _status,
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All Status')),
                          DropdownMenuItem(value: 'published', child: Text('Published')),
                          DropdownMenuItem(value: 'draft', child: Text('Draft')),
                        ],
                        onChanged: (v) => setState(() => _status = v ?? 'all'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<CourseModel>>(
              stream: service.getAllCourses(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Center(child: Text('Failed to load courses'));
                }
                var items = snapshot.data ?? [];
                final search = _searchCtrl.text.trim().toLowerCase();
                if (search.isNotEmpty) {
                  items = items
                      .where((c) =>
                          c.title.toLowerCase().contains(search) ||
                          c.teacherName.toLowerCase().contains(search))
                      .toList();
                }
                if (_category != 'all') {
                  items = items.where((c) => c.category == _category).toList();
                }
                if (_status == 'published') {
                  items = items.where((c) => c.isPublished).toList();
                } else if (_status == 'draft') {
                  items = items.where((c) => !c.isPublished).toList();
                }

                if (items.isEmpty) return const Center(child: Text('No courses found'));
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  itemBuilder: (_, i) => _CourseCard(course: items[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseCard extends ConsumerWidget {
  final CourseModel course;
  const _CourseCard({required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(courseServiceProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 88,
                height: 70,
                child: course.thumbnail.isEmpty
                    ? Container(
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.image_not_supported),
                      )
                    : Image.network(course.thumbnail, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(course.teacherName,
                      style: const TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text('Rs ${course.discountPrice > 0 ? course.discountPrice : course.price}  •  ${course.totalStudents} students'),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: course.isPublished
                          ? AppColors.success.withOpacity(0.1)
                          : Colors.amber.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      course.isPublished ? 'Published' : 'Draft',
                      style: TextStyle(
                        color: course.isPublished ? AppColors.success : Colors.amber.shade800,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _editTitleDialog(context, service, course),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () async {
                    await service.deleteCourse(course.courseId);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Course deleted')),
                      );
                    }
                  },
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                ),
                Switch(
                  value: course.isPublished,
                  onChanged: (v) => service.publishCourse(course.courseId, v),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editTitleDialog(
    BuildContext context,
    CourseService service,
    CourseModel course,
  ) async {
    final ctrl = TextEditingController(text: course.title);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Course Title'),
        content: TextField(controller: ctrl),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await service.updateCourse(course.courseId, {'title': ctrl.text.trim()});
    }
  }
}

