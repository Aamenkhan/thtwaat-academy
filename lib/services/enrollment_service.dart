import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/enrollment_model.dart';

final enrollmentServiceProvider = Provider<EnrollmentService>((ref) => EnrollmentService());

typedef EnrollmentCheckParams = ({String userId, String courseId});

final enrollmentStatusProvider = FutureProvider.family<bool, EnrollmentCheckParams>((ref, params) async {
  if (params.userId.isEmpty || params.courseId.isEmpty) return false;
  return ref.watch(enrollmentServiceProvider).isEnrolled(params.userId, params.courseId);
});

class EnrollmentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  // Local cache for performance
  final Map<String, bool> _enrollmentCache = {};

  String _getCacheKey(String userId, String courseId) => '${userId}_$courseId';

  Future<bool> isEnrolled(String userId, String courseId) async {
    final cacheKey = _getCacheKey(userId, courseId);
    if (_enrollmentCache.containsKey(cacheKey)) {
      return _enrollmentCache[cacheKey]!;
    }

    final enrollment = await getEnrollment(userId, courseId);
    final enrolled = enrollment != null;
    _enrollmentCache[cacheKey] = enrolled;
    return enrolled;
  }

  Future<EnrollmentModel?> getEnrollment(String userId, String courseId) async {
    try {
      final snap = await _db
          .collection('enrollments')
          .where('userId', isEqualTo: userId)
          .where('courseId', isEqualTo: courseId)
          .limit(1)
          .get();

      if (snap.docs.isNotEmpty) {
        return EnrollmentModel.fromFirestore(snap.docs.first.data(), snap.docs.first.id);
      }
      return null;
    } catch (e) {
      print('Error getting enrollment: $e');
      return null;
    }
  }

  Future<void> enrollFree(String userId, String courseId) async {
    final id = _db.collection('enrollments').doc().id;
    final enrollment = EnrollmentModel(
      enrollmentId: id,
      userId: userId,
      courseId: courseId,
      paymentId: 'FREE_ENROLLMENT',
      amount: 0.0,
      enrolledAt: DateTime.now(),
      status: 'active',
    );

    await _db.collection('enrollments').doc(id).set(enrollment.toMap());
    
    // Update cache
    _enrollmentCache[_getCacheKey(userId, courseId)] = true;
  }

  Stream<List<EnrollmentModel>> getUserEnrollments(String userId) {
    return _db
        .collection('enrollments')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => EnrollmentModel.fromFirestore(doc.data(), doc.id)).toList());
  }

  Future<bool> checkLessonAccess(String userId, String courseId, bool isFree) async {
    if (isFree) return true;
    return await isEnrolled(userId, courseId);
  }
  
  // Clear cache for a specific user (useful on logout)
  void clearCache(String userId) {
    _enrollmentCache.removeWhere((key, value) => key.startsWith('${userId}_'));
  }
}
