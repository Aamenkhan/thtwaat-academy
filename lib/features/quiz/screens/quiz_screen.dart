import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../services/quiz_service.dart';

class QuizScreen extends StatefulWidget {
  final String quizId;
  const QuizScreen({super.key, required this.quizId});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final _service = QuizService();
  int _index = 0;
  List<int> _answers = [];
  int _timeLeft = 0;
  Timer? _timer;
  bool _loading = true;
  String? _error;
  dynamic _quiz;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final q = await _service.getQuiz(widget.quizId);
      if (q == null) {
        _error = 'Quiz not found';
      } else {
        _quiz = q;
        _answers = List.filled(q.questions.length, -1);
        _timeLeft = q.timeLimit;
        if (_timeLeft > 0) {
          _timer = Timer.periodic(const Duration(seconds: 1), (t) {
            if (_timeLeft <= 0) {
              t.cancel();
              _submit();
            } else {
              if (mounted) setState(() => _timeLeft--);
            }
          });
        }
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) return Scaffold(body: Center(child: Text(_error!)));

    final q = _quiz;
    final question = q.questions[_index];
    final total = q.questions.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Question ${_index + 1}/$total'),
        actions: [if (_timeLeft > 0) Padding(padding: const EdgeInsets.all(16), child: Center(child: Text('${_timeLeft}s')))],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(value: (_index + 1) / total),
            const SizedBox(height: 16),
            Text(question.question, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...List.generate(question.options.length, (i) => RadioListTile<int>(
                  value: i,
                  groupValue: _answers[_index],
                  onChanged: (v) => setState(() => _answers[_index] = v ?? -1),
                  title: Text(question.options[i]),
                )),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _answers[_index] == -1
                    ? null
                    : () {
                        if (_index == total - 1) {
                          _submit();
                        } else {
                          setState(() => _index++);
                        }
                      },
                child: Text(_index == total - 1 ? 'Submit' : 'Next'),
              ),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() => _loading = true);
    final userId = 'anonymous';
    final result = await _service.submitQuiz(userId, widget.quizId, _answers);
    if (!mounted) return;
    context.go('/quiz-result/${widget.quizId}', extra: result.toMap());
  }
}
