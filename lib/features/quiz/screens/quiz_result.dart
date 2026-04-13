import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class QuizResult extends StatelessWidget {
  final String quizId;
  const QuizResult({super.key, required this.quizId});

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    final data = extra is Map<String, dynamic> ? extra : <String, dynamic>{};
    final score = (data['score'] ?? 0) as int;
    final total = (data['total'] ?? 0) as int;
    final passed = (data['passed'] ?? false) as bool;
    final submitted = ((data['submittedAnswers'] ?? []) as List).cast<int>();
    final correct = ((data['correctAnswers'] ?? []) as List).cast<int>();

    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Result')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                Icon(passed ? Icons.verified : Icons.cancel, size: 72, color: passed ? Colors.green : Colors.red),
                const SizedBox(height: 8),
                Text('$score/$total', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
                Text(passed ? 'Pass' : 'Fail', style: TextStyle(fontSize: 18, color: passed ? Colors.green : Colors.red)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Answers Review', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 8),
          ...List.generate(total, (i) {
            final ok = i < submitted.length && i < correct.length && submitted[i] == correct[i];
            return Card(
              child: ListTile(
                leading: Icon(ok ? Icons.check_circle : Icons.cancel, color: ok ? Colors.green : Colors.red),
                title: Text('Question ${i + 1}'),
                subtitle: Text('Your answer: ${i < submitted.length ? submitted[i] + 1 : '-'} | Correct: ${i < correct.length ? correct[i] + 1 : '-'}'),
              ),
            );
          }),
          const SizedBox(height: 12),
          if (!passed)
            ElevatedButton(
              onPressed: () => context.go('/quiz/$quizId'),
              child: const Text('Retake Quiz'),
            ),
          if (passed)
            ElevatedButton(
              onPressed: () => context.go('/courses'),
              child: const Text('Next Lesson'),
            ),
          if (passed)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Great! Certificate will unlock after course completion.', textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}
