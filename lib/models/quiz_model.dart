import 'package:cloud_firestore/cloud_firestore.dart';

class QuestionModel {
  final String question;
  final List<String> options;
  final int correctIndex;

  const QuestionModel({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  factory QuestionModel.fromMap(Map<String, dynamic> map) {
    return QuestionModel(
      question: (map['question'] ?? '') as String,
      options: ((map['options'] ?? []) as List).map((e) => e.toString()).toList(),
      correctIndex: (map['correctIndex'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'question': question,
      'options': options,
      'correctIndex': correctIndex,
    };
  }
}

class QuizModel {
  final String quizId;
  final String courseId;
  final String lessonId;
  final String title;
  final List<QuestionModel> questions;
  final int passingScore;
  final int timeLimit;

  const QuizModel({
    required this.quizId,
    required this.courseId,
    required this.lessonId,
    required this.title,
    required this.questions,
    required this.passingScore,
    required this.timeLimit,
  });

  factory QuizModel.fromFirestore(Map<String, dynamic> map, String docId) {
    return QuizModel(
      quizId: docId,
      courseId: (map['courseId'] ?? '') as String,
      lessonId: (map['lessonId'] ?? '') as String,
      title: (map['title'] ?? '') as String,
      questions: ((map['questions'] ?? []) as List)
          .map((e) => QuestionModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      passingScore: (map['passingScore'] ?? 0) as int,
      timeLimit: (map['timeLimit'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId,
      'lessonId': lessonId,
      'title': title,
      'questions': questions.map((q) => q.toMap()).toList(),
      'passingScore': passingScore,
      'timeLimit': timeLimit,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
