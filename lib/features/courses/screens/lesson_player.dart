import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/widgets/enrollment_bottom_sheet.dart';
import '../../../core/widgets/lesson_tile.dart';
import '../../../core/widgets/video_player_widget.dart';
import '../../../models/course_model.dart';
import '../../../models/lesson_model.dart';
import '../../../services/course_service.dart';
import '../../../services/enrollment_service.dart';

class LessonPlayer extends StatefulWidget {
  final String lessonId;
  const LessonPlayer({super.key, required this.lessonId});

  @override
  State<LessonPlayer> createState() => _LessonPlayerState();
}

class _LessonPlayerState extends State<LessonPlayer> {
  final _db = FirebaseFirestore.instance;
  final _courseService = CourseService();
  final _enrollmentService = EnrollmentService();
  final _uid = FirebaseAuth.instance.currentUser?.uid ?? '';

  bool _loading = true;
  String? _error;
  String _courseId = '';
  String _moduleId = '';
  String _courseName = '';
  String _teacherName = '';

  List<LessonModel> _lessons = [];
  int _currentIndex = 0;
  Set<String> _completed = {};
  bool _isEnrolled = false;
  bool _showDemoBanner = true;
  CourseModel? _course;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final currentSnap = await _db
          .collectionGroup('lessons')
          .where('lessonId', isEqualTo: widget.lessonId)
          .limit(1)
          .get();

      if (currentSnap.docs.isEmpty) {
        setState(() {
          _loading = false;
          _error = 'Lesson not found';
        });
        return;
      }

      final lessonDoc = currentSnap.docs.first;
      final currentData = lessonDoc.data();
      _courseId = (currentData['courseId'] ?? '').toString();
      _moduleId = (currentData['moduleId'] ?? '').toString();

      final courseDoc = await _db.collection('courses').doc(_courseId).get();
      _courseName = (courseDoc.data()?['title'] ?? 'Course').toString();
      _teacherName = (courseDoc.data()?['teacherName'] ?? 'Teacher').toString();
      _course = CourseModel.fromFirestore(courseDoc.data() ?? {}, courseDoc.id);

      final lessonsSnap = await _db
          .collection('courses')
          .doc(_courseId)
          .collection('modules')
          .doc(_moduleId)
          .collection('lessons')
          .orderBy('order')
          .get();

      _lessons = lessonsSnap.docs
          .map((d) => LessonModel.fromFirestore(d.data(), d.id))
          .toList();

      _currentIndex = _lessons.indexWhere((l) => l.lessonId == widget.lessonId);
      if (_currentIndex < 0) _currentIndex = 0;

      if (_uid.isNotEmpty) {
        _isEnrolled = await _enrollmentService.isEnrolled(_uid, _courseId);
        final progressDoc = await _db.collection('progress').doc('${_uid}_$_courseId').get();
        _completed = (progressDoc.data()?['completedLessons'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toSet();
      }

      setState(() => _loading = false);
    } catch (_) {
      setState(() {
        _loading = false;
        _error = 'Unable to load lesson player';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) return Scaffold(body: Center(child: Text(_error!)));

    final lesson = _lessons[_currentIndex];
    final isCompleted = _completed.contains(lesson.lessonId);
    final hasAccess = lesson.isFree || _isEnrolled;
    final firstFree = _lessons.where((e) => e.isFree).cast<LessonModel?>().firstWhere((e) => e != null, orElse: () => null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lesson Player'),
        actions: [
          IconButton(onPressed: _openLessonSheet, icon: const Icon(Icons.playlist_play))
        ],
      ),
      body: Column(
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: lesson.type == 'pdf' ? 9 / 14 : 16 / 9,
                child: VideoPlayerWidget(
                  youtubeUrl: lesson.youtubeUrl,
                  driveUrl: lesson.driveUrl,
                  pdfUrl: lesson.pdfUrl,
                  type: lesson.type,
                ),
              ),
              if (!hasAccess) _buildPaywallOverlay(firstFree),
              if (lesson.isFree && !_isEnrolled && _showDemoBanner)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Card(
                    color: Colors.black87,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'You are watching a free demo. Enroll to access all lessons.',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _openEnrollSheet(),
                            child: const Text('Enroll', style: TextStyle(color: Colors.amber)),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _showDemoBanner = false),
                            icon: const Icon(Icons.close, color: Colors.white, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(lesson.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(_courseName, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 2),
                Text('by $_teacherName • ${lesson.duration} mins', style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: (!hasAccess || isCompleted) ? null : _markCurrentComplete,
                  icon: Icon(isCompleted ? Icons.check_circle : Icons.check),
                  label: Text(isCompleted ? 'Completed' : 'Mark as Complete'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _currentIndex > 0 ? () => setState(() => _currentIndex--) : null,
                        icon: const Icon(Icons.chevron_left),
                        label: const Text('Previous'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _currentIndex < _lessons.length - 1 ? () => setState(() => _currentIndex++) : null,
                        icon: const Icon(Icons.chevron_right),
                        label: const Text('Next'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPaywallOverlay(LessonModel? firstFree) {
    return Positioned.fill(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: Container(
            color: Colors.black45,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock, size: 46, color: Colors.white),
                    const SizedBox(height: 8),
                    const Text('This lesson is locked', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('Enroll to unlock all ${_lessons.length} lessons', style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 10),
                    if (_course != null)
                      Text('Rs ${(_course!.discountPrice > 0 ? _course!.discountPrice : _course!.price).toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    ElevatedButton(onPressed: _openEnrollSheet, child: const Text('Enroll Now')),
                    TextButton(
                      onPressed: firstFree == null
                          ? null
                          : () {
                              final i = _lessons.indexWhere((e) => e.lessonId == firstFree.lessonId);
                              if (i >= 0) setState(() => _currentIndex = i);
                            },
                      child: const Text('Watch Free Demo', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _markCurrentComplete() async {
    final lesson = _lessons[_currentIndex];
    if (_uid.isEmpty || _courseId.isEmpty) return;

    try {
      await _courseService.markLessonComplete(_uid, _courseId, lesson.lessonId);
      setState(() => _completed.add(lesson.lessonId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lesson marked complete')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save progress')));
      }
    }
  }

  void _openEnrollSheet() {
    if (_course == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => EnrollmentBottomSheet(
        course: _course!,
        lessonCount: _lessons.length,
        onEnroll: () => context.go(AppRoutes.paymentPath(_courseId)),
      ),
    );
  }

  void _openLessonSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.65,
          child: ListView.builder(
            itemCount: _lessons.length,
            itemBuilder: (_, index) {
              final lesson = _lessons[index];
              final isCurrent = index == _currentIndex;
              final done = _completed.contains(lesson.lessonId);

              return LessonTile(
                lesson: lesson,
                isEnrolled: _isEnrolled,
                isCompleted: done,
                onTap: () {
                  Navigator.pop(context);
                  if (lesson.isFree || _isEnrolled) {
                    setState(() => _currentIndex = index);
                  } else {
                    _openEnrollSheet();
                  }
                },
              );
            },
          ),
        );
      },
    );
  }
}
