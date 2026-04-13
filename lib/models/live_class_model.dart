import 'package:cloud_firestore/cloud_firestore.dart';

class LiveClassModel {
  final String id;
  final String title;
  final String description;
  final String teacherId;
  final String teacherName;
  final DateTime scheduledAt;
  final String meetingLink;
  final String type; // 'live_class' or 'seminar'
  final String status; // 'upcoming', 'live', 'completed'
  final String imageUrl;

  const LiveClassModel({
    required this.id,
    required this.title,
    required this.description,
    required this.teacherId,
    required this.teacherName,
    required this.scheduledAt,
    required this.meetingLink,
    required this.type,
    required this.status,
    required this.imageUrl,
  });

  factory LiveClassModel.fromFirestore(Map<String, dynamic> map, String docId) {
    final dt = map['scheduledAt'];
    return LiveClassModel(
      id: docId,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      teacherId: map['teacherId'] ?? '',
      teacherName: map['teacherName'] ?? '',
      scheduledAt: dt is Timestamp ? dt.toDate() : DateTime.now(),
      meetingLink: map['meetingLink'] ?? '',
      type: map['type'] ?? 'live_class',
      status: map['status'] ?? 'upcoming',
      imageUrl: map['imageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'meetingLink': meetingLink,
      'type': type,
      'status': status,
      'imageUrl': imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
