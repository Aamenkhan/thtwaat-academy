import 'package:flutter/material.dart';
import '../../models/lesson_model.dart';

class LessonTile extends StatelessWidget {
  final LessonModel lesson;
  final bool isEnrolled;
  final bool isCompleted;
  final VoidCallback onTap;

  const LessonTile({
    super.key,
    required this.lesson,
    required this.isEnrolled,
    required this.isCompleted,
    required this.onTap,
  });

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'youtube':
      case 'video':
        return Icons.play_circle_outline;
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'quiz':
        return Icons.quiz_outlined;
      case 'live':
        return Icons.live_tv_outlined;
      default:
        return Icons.play_lesson_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasAccess = lesson.isFree || isEnrolled;

    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          _getIconForType(lesson.type),
          color: Theme.of(context).primaryColor,
        ),
      ),
      title: Text(
        lesson.title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text('${lesson.duration} mins'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (lesson.isFree)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Free',
                style: TextStyle(
                  color: Colors.green,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          if (isCompleted)
            const Icon(Icons.check_circle, color: Colors.green)
          else if (!hasAccess)
            const Icon(Icons.lock_outline, color: Colors.grey)
        ],
      ),
      onTap: onTap,
    );
  }
}
