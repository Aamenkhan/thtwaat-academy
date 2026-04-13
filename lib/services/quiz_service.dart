import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/quiz_model.dart';

final quizServiceProvider = Provider<QuizService>((ref) => QuizService());

class QuizResultModel {
  final int score;
  final int total;
  final bool passed;
  final List<int> submittedAnswers;
  final List<int> correctAnswers;

  const QuizResultModel({
    required this.score,
    required this.total,
    required this.passed,
    required this.submittedAnswers,
    required this.correctAnswers,
  });

  factory QuizResultModel.fromMap(Map<String, dynamic> map) {
    return QuizResultModel(
      score: (map['score'] ?? 0) as int,
      total: (map['total'] ?? 0) as int,
      passed: (map['passed'] ?? false) as bool,
      submittedAnswers: ((map['submittedAnswers'] ?? []) as List).cast<int>(),
      correctAnswers: ((map['correctAnswers'] ?? []) as List).cast<int>(),
    );
  }

  Map<String, dynamic> toMap() => {
        'score': score,
        'total': total,
        'passed': passed,
        'submittedAnswers': submittedAnswers,
        'correctAnswers': correctAnswers,
      };
}

class QuizService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> createQuiz(QuizModel quiz) async {
    await _db.collection('quizzes').doc(quiz.quizId).set(quiz.toMap(), SetOptions(merge: true));
  }

  Future<QuizModel?> getQuiz(String quizId) async {
    final d = await _db.collection('quizzes').doc(quizId).get();
    if (!d.exists || d.data() == null) return null;
    return QuizModel.fromFirestore(d.data()!, d.id);
  }

  Future<QuizResultModel> submitQuiz(String userId, String quizId, List<int> answers) async {
    final quiz = await getQuiz(quizId);
    if (quiz == null) throw Exception('Quiz not found');

    int score = 0;
    final correct = <int>[];
    for (int i = 0; i < quiz.questions.length; i++) {
      final ans = i < answers.length ? answers[i] : -1;
      final c = quiz.questions[i].correctIndex;
      correct.add(c);
      if (ans == c) score++;
    }
    final passed = score >= quiz.passingScore;

    final result = QuizResultModel(
      score: score,
      total: quiz.questions.length,
      passed: passed,
      submittedAnswers: answers,
      correctAnswers: correct,
    );

    await _db.collection('quizResults').doc('${userId}_$quizId').set({
      'userId': userId,
      'quizId': quizId,
      'courseId': quiz.courseId,
      ...result.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    return result;
  }

  Future<QuizResultModel?> getQuizResult(String userId, String quizId) async {
    final d = await _db.collection('quizResults').doc('${userId}_$quizId').get();
    if (!d.exists || d.data() == null) return null;
    return QuizResultModel.fromMap(d.data()!);
  }

  Stream<List<QuizResultModel>> getUserQuizHistory(String userId) {
    return _db
        .collection('quizResults')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => QuizResultModel.fromMap(d.data())).toList());
  }
}
