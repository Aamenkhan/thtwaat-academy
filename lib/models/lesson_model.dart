import 'package:cloud_firestore/cloud_firestore.dart';

class LessonModel {
  final String lessonId;
  final String moduleId;
  final String courseId;
  final String title;
  final String type;
  final String? youtubeUrl;
  final String? driveUrl;
  final String? pdfUrl;
  final int order;
  final int duration;
  final bool isFree;

  const LessonModel({
    required this.lessonId,
    required this.moduleId,
    required this.courseId,
    required this.title,
    required this.type,
    this.youtubeUrl,
    this.driveUrl,
    this.pdfUrl,
    required this.order,
    required this.duration,
    required this.isFree,
  });

  factory LessonModel.fromFirestore(Map<String, dynamic> map, String docId) {
    return LessonModel(
      lessonId: docId,
      moduleId: (map['moduleId'] ?? '') as String,
      courseId: (map['courseId'] ?? '') as String,
      title: (map['title'] ?? '') as String,
      type: (map['type'] ?? 'youtube') as String,
      youtubeUrl: map['youtubeUrl'] as String?,
      driveUrl: map['driveUrl'] as String?,
      pdfUrl: map['pdfUrl'] as String?,
      order: (map['order'] ?? 0) as int,
      duration: (map['duration'] ?? 0) as int,
      isFree: (map['isFree'] ?? false) as bool,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'moduleId': moduleId,
      'courseId': courseId,
      'title': title,
      'type': type,
      'youtubeUrl': youtubeUrl,
      'driveUrl': driveUrl,
      'pdfUrl': pdfUrl,
      'order': order,
      'duration': duration,
      'isFree': isFree,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  bool isYoutube() => (youtubeUrl ?? '').trim().isNotEmpty;
  bool isDrive() => (driveUrl ?? '').trim().isNotEmpty;
  bool isPDF() => (pdfUrl ?? '').trim().isNotEmpty;
  bool isDemo() => isFree;

  String? getYoutubeId() {
    final url = (youtubeUrl ?? '').trim();
    if (url.isEmpty) return null;

    final uri = Uri.tryParse(url);
    if (uri == null) return null;

    if (uri.host.contains('youtu.be')) {
      final segments = uri.pathSegments;
      return segments.isNotEmpty ? segments.first : null;
    }

    if (uri.host.contains('youtube.com')) {
      final queryId = uri.queryParameters['v'];
      if (queryId != null && queryId.isNotEmpty) return queryId;

      final segments = uri.pathSegments;
      if (segments.length >= 2 && (segments.first == 'embed' || segments.first == 'shorts')) {
        return segments[1];
      }
    }

    return null;
  }

  String? getDriveEmbedUrl() {
    final url = (driveUrl ?? '').trim();
    if (url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.host.contains('drive.google.com')) return null;

    final match = RegExp(r'/file/d/([^/]+)/').firstMatch(url);
    if (match != null) {
      final id = match.group(1);
      if (id != null && id.isNotEmpty) {
        return 'https://drive.google.com/file/d/$id/preview';
      }
    }

    final id = uri.queryParameters['id'];
    if (id != null && id.isNotEmpty) {
      return 'https://drive.google.com/file/d/$id/preview';
    }

    return null;
  }
}
