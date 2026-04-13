import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/course_model.dart';
import '../models/lesson_model.dart';

final courseServiceProvider = Provider<CourseService>((ref) => CourseService());

class ProgressModel {
  final String userId;
  final String courseId;
  final List<String> completedLessons;
  final double percentage;
  final String? lastWatched;

  const ProgressModel({
    required this.userId,
    required this.courseId,
    required this.completedLessons,
    required this.percentage,
    this.lastWatched,
  });

  factory ProgressModel.fromMap(Map<String, dynamic> map) {
    return ProgressModel(
      userId: (map['userId'] ?? '') as String,
      courseId: (map['courseId'] ?? '') as String,
      completedLessons:
          ((map['completedLessons'] ?? []) as List).map((e) => e.toString()).toList(),
      percentage: (map['percentage'] ?? 0).toDouble(),
      lastWatched: map['lastWatched']?.toString(),
    );
  }
}

class CourseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _courses => _firestore.collection('courses');

  Stream<List<CourseModel>> getAllCourses() {
    return _courses
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => CourseModel.fromFirestore(doc.data(), doc.id)).toList());
  }

  Future<CourseModel?> getCourseById(String courseId) async {
    final doc = await _courses.doc(courseId).get();
    if (!doc.exists || doc.data() == null) return null;
    return CourseModel.fromFirestore(doc.data()!, doc.id);
  }

  Future<void> createCourse(CourseModel course) async {
    await _courses.doc(course.courseId).set(course.toMap());
  }

  Future<void> updateCourse(String courseId, Map<String, dynamic> data) async {
    await _courses.doc(courseId).update({...data, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> deleteCourse(String courseId) async {
    await _courses.doc(courseId).delete();
  }

  Future<void> publishCourse(String courseId, bool isPublished) async {
    await _courses
        .doc(courseId)
        .update({'isPublished': isPublished, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Stream<List<CourseModel>> getCoursesByTeacher(String teacherId) {
    return _courses
        .where('teacherId', isEqualTo: teacherId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => CourseModel.fromFirestore(doc.data(), doc.id)).toList());
  }

  Future<void> addLesson(String courseId, String moduleId, LessonModel lesson) async {
    final moduleRef = _courses.doc(courseId).collection('modules').doc(moduleId);
    await moduleRef.set({'title': 'Module', 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true));

    await moduleRef.collection('lessons').doc(lesson.lessonId).set(lesson.toMap());
  }

  Stream<List<LessonModel>> getLessons(String courseId, String moduleId) {
    return _courses
        .doc(courseId)
        .collection('modules')
        .doc(moduleId)
        .collection('lessons')
        .orderBy('order')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => LessonModel.fromFirestore(doc.data(), doc.id)).toList());
  }

  Future<void> deleteLesson(String courseId, String moduleId, String lessonId) async {
    await _courses
        .doc(courseId)
        .collection('modules')
        .doc(moduleId)
        .collection('lessons')
        .doc(lessonId)
        .delete();
  }

  Future<List<Map<String, dynamic>>> getEnrolledStudents(String courseId) async {
    final enrollments = await _firestore.collection('enrollments').where('courseId', isEqualTo: courseId).get();
    return enrollments.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
  }

  Future<void> markLessonComplete(String userId, String courseId, String lessonId) async {
    final progressRef = _firestore.collection('progress').doc('${userId}_$courseId');

    final lessonCountSnap = await _firestore
        .collection('courses')
        .doc(courseId)
        .collection('modules')
        .get();

    int totalLessons = 0;
    for (final module in lessonCountSnap.docs) {
      final lessons = await module.reference.collection('lessons').get();
      totalLessons += lessons.docs.length;
    }

    final current = await progressRef.get();
    final completed = (current.data()?['completedLessons'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toSet();
    completed.add(lessonId);

    final percentage = totalLessons == 0 ? 0.0 : (completed.length / totalLessons) * 100;

    await progressRef.set({
      'userId': userId,
      'courseId': courseId,
      'completedLessons': completed.toList(),
      'percentage': percentage,
      'lastWatched': lessonId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (totalLessons > 0 && completed.length >= totalLessons) {
      await _triggerCertificate(userId, courseId);
    }
  }

  Future<bool> isLessonCompleted(String userId, String lessonId) async {
    final progress = await _firestore.collection('progress').where('userId', isEqualTo: userId).get();
    for (final doc in progress.docs) {
      final list = (doc.data()['completedLessons'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();
      if (list.contains(lessonId)) return true;
    }
    return false;
  }

  Stream<ProgressModel> getLessonProgress(String userId, String courseId) {
    final ref = _firestore.collection('progress').doc('${userId}_$courseId');
    return ref.snapshots().map((snap) {
      final data = snap.data() ?? {
        'userId': userId,
        'courseId': courseId,
        'completedLessons': <String>[],
        'percentage': 0.0,
      };
      return ProgressModel.fromMap(data);
    });
  }

  Future<void> _triggerCertificate(String userId, String courseId) async {
    final existing = await _firestore
        .collection('certificates')
        .where('userId', isEqualTo: userId)
        .where('courseId', isEqualTo: courseId)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) return;

    await _firestore.collection('certificates').add({
      'userId': userId,
      'courseId': courseId,
      'issuedAt': FieldValue.serverTimestamp(),
      'status': 'unlocked',
    });
  }
}
