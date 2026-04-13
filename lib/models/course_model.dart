import 'package:cloud_firestore/cloud_firestore.dart';

class CourseModel {
  final String courseId;
  final String title;
  final String description;
  final String teacherId;
  final String teacherName;
  final String thumbnail;
  final String category;
  final double price;
  final double discountPrice;
  final bool isPublished;
  final int totalStudents;
  final DateTime createdAt;

  const CourseModel({
    required this.courseId,
    required this.title,
    required this.description,
    required this.teacherId,
    required this.teacherName,
    required this.thumbnail,
    required this.category,
    required this.price,
    required this.discountPrice,
    required this.isPublished,
    required this.totalStudents,
    required this.createdAt,
  });

  factory CourseModel.fromFirestore(Map<String, dynamic> map, String docId) {
    final createdAtValue = map['createdAt'];
    return CourseModel(
      courseId: docId,
      title: (map['title'] ?? '') as String,
      description: (map['description'] ?? '') as String,
      teacherId: (map['teacherId'] ?? '') as String,
      teacherName: (map['teacherName'] ?? '') as String,
      thumbnail: (map['thumbnail'] ?? '') as String,
      category: (map['category'] ?? 'General') as String,
      price: (map['price'] ?? 0).toDouble(),
      discountPrice: (map['discountPrice'] ?? 0).toDouble(),
      isPublished: (map['isPublished'] ?? false) as bool,
      totalStudents: (map['totalStudents'] ?? 0) as int,
      createdAt: createdAtValue is Timestamp
          ? createdAtValue.toDate()
          : DateTime.tryParse(createdAtValue?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'thumbnail': thumbnail,
      'category': category,
      'price': price,
      'discountPrice': discountPrice,
      'isPublished': isPublished,
      'totalStudents': totalStudents,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

