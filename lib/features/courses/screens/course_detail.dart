import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/widgets/enrollment_bottom_sheet.dart';
import '../../../core/widgets/lesson_tile.dart';
import '../../../models/course_model.dart';
import '../../../models/lesson_model.dart';
import '../../../services/course_service.dart';
import '../../../services/enrollment_service.dart';

class CourseDetail extends ConsumerStatefulWidget {
  final String courseId;
  const CourseDetail({super.key, required this.courseId});

  @override
  ConsumerState<CourseDetail> createState() => _CourseDetailState();
}

class _CourseDetailState extends ConsumerState<CourseDetail> {
  final _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return FutureBuilder<CourseModel?>(
      future: CourseService().getCourseById(widget.courseId),
      builder: (_, courseSnap) {
        if (!courseSnap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final course = courseSnap.data;
        if (course == null) return const Scaffold(body: Center(child: Text('Course not found')));

        final enrolledAsync = ref.watch(
          enrollmentStatusProvider((userId: uid, courseId: course.courseId)),
        );

        return enrolledAsync.when(
          data: (isEnrolled) {
            final displayPrice = course.discountPrice > 0 ? course.discountPrice : course.price;
            return Scaffold(
              appBar: AppBar(title: const Text('Course Detail')),
              body: FutureBuilder<List<_ModuleWithLessons>>(
                future: _loadModules(course.courseId),
                builder: (_, moduleSnap) {
                  if (!moduleSnap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final modules = moduleSnap.data!;
                  final allLessons = modules.expand((m) => m.lessons).toList();
                  final freeLessons = allLessons.where((l) => l.isFree).toList();
                  final firstFree = freeLessons.isNotEmpty ? freeLessons.first : null;

                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: course.thumbnail.isEmpty
                                ? Container(height: 190, color: Colors.grey.shade300)
                                : Image.network(course.thumbnail, height: 190, width: double.infinity, fit: BoxFit.cover),
                          ),
                          if (firstFree != null)
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                icon: const Icon(Icons.play_arrow, color: Colors.white),
                                onPressed: () => context.go(AppRoutes.lessonPath(firstFree.lessonId)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(course.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(course.description),
                      const SizedBox(height: 10),
                      Row(children: [
                        const CircleAvatar(child: Icon(Icons.person)),
                        const SizedBox(width: 8),
                        Text(course.teacherName),
                        const Spacer(),
                        const Icon(Icons.star, color: Colors.amber, size: 18),
                        const Text(' 4.7'),
                      ]),
                      const SizedBox(height: 8),
                      Text('${course.totalStudents} students • ${allLessons.length} lessons'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${freeLessons.length} free lessons available',
                          style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...modules.map((module) => ExpansionTile(
                            title: Text(module.title),
                            children: module.lessons.map((lesson) {
                              final isCompleted = false;
                              return LessonTile(
                                lesson: lesson,
                                isEnrolled: isEnrolled,
                                isCompleted: isCompleted,
                                onTap: () {
                                  if (lesson.isFree || isEnrolled) {
                                    context.go(AppRoutes.lessonPath(lesson.lessonId));
                                  } else {
                                    _showEnrollSheet(course, allLessons.length);
                                  }
                                },
                              );
                            }).toList(),
                          )),
                      const SizedBox(height: 14),
                      if (!isEnrolled && displayPrice > 0) ...[
                        OutlinedButton(
                          onPressed: firstFree == null
                              ? null
                              : () => context.go(AppRoutes.lessonPath(firstFree.lessonId)),
                          child: const Text('Watch Free Demo'),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () => _showEnrollSheet(course, allLessons.length),
                          child: Text('Enroll Now Rs ${displayPrice.toStringAsFixed(0)}'),
                        ),
                        const SizedBox(height: 6),
                        Text('${freeLessons.length} free lessons to try',
                            textAlign: TextAlign.center),
                      ],
                      if (!isEnrolled && displayPrice == 0)
                        ElevatedButton(
                          onPressed: () async {
                            await ref.read(enrollmentServiceProvider).enrollFree(uid, course.courseId);
                            if (mounted) setState(() {});
                          },
                          child: const Text('Enroll Free'),
                        ),
                      if (isEnrolled)
                        Column(
                          children: [
                            ElevatedButton(
                              onPressed: () {
                                final first = allLessons.isNotEmpty ? allLessons.first : null;
                                if (first != null) context.go(AppRoutes.lessonPath(first.lessonId));
                              },
                              child: const Text('Continue Learning'),
                            ),
                            const SizedBox(height: 8),
                            StreamBuilder(
                              stream: CourseService().getLessonProgress(uid, course.courseId),
                              builder: (_, snap) {
                                final progress = snap.data;
                                final percent = progress == null ? 0.0 : progress.percentage / 100;
                                return LinearProgressIndicator(value: percent.clamp(0, 1));
                              },
                            )
                          ],
                        ),
                    ],
                  );
                },
              ),
            );
          },
          loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (_, __) => const Scaffold(body: Center(child: Text('Failed to load enrollment state'))),
        );
      },
    );
  }

  Future<List<_ModuleWithLessons>> _loadModules(String courseId) async {
    final modulesSnap = await _db.collection('courses').doc(courseId).collection('modules').get();
    final modules = <_ModuleWithLessons>[];
    for (final m in modulesSnap.docs) {
      final ls = await m.reference.collection('lessons').orderBy('order').get();
      modules.add(
        _ModuleWithLessons(
          title: (m.data()['title'] ?? 'Module').toString(),
          lessons: ls.docs.map((d) => LessonModel.fromFirestore(d.data(), d.id)).toList(),
        ),
      );
    }
    return modules;
  }

  void _showEnrollSheet(CourseModel course, int lessonCount) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => EnrollmentBottomSheet(
        course: course,
        lessonCount: lessonCount,
        quizCount: 0,
        onEnroll: () => context.go(AppRoutes.paymentPath(course.courseId)),
      ),
    );
  }
}

class _ModuleWithLessons {
  final String title;
  final List<LessonModel> lessons;
  _ModuleWithLessons({required this.title, required this.lessons});
}
