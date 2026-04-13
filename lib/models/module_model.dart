import 'package:cloud_firestore/cloud_firestore.dart';

class ModuleModel {
  final String moduleId;
  final String courseId;
  final String name;
  final int order;

  ModuleModel({
    required this.moduleId,
    required this.courseId,
    required this.name,
    this.order = 0,
  });

  factory ModuleModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ModuleModel(
      moduleId: doc.id,
      courseId: data['courseId'] ?? '',
      name: data['name'] ?? '',
      order: (data['order'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'moduleId': moduleId,
        'courseId': courseId,
        'name': name,
        'order': order,
      };
}
