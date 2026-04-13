import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../models/lesson_model.dart';
import '../../../services/storage_service.dart';

class ManageLessons extends StatefulWidget {
  final String courseId;
  const ManageLessons({super.key, required this.courseId});

  @override
  State<ManageLessons> createState() => _ManageLessonsState();
}

class _ManageLessonsState extends State<ManageLessons> {
  final _db = FirebaseFirestore.instance;
  final _storage = StorageService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Modules & Lessons')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addModuleDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Module'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _db
            .collection('courses')
            .doc(widget.courseId)
            .collection('modules')
            .orderBy('order')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return const Center(child: Text('Failed to load modules'));
          final modules = snapshot.data?.docs ?? [];
          if (modules.isEmpty) {
            return const Center(child: Text('No modules yet. Add your first module.'));
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: modules.map((m) => _moduleCard(m)).toList(),
          );
        },
      ),
    );
  }

  Widget _moduleCard(QueryDocumentSnapshot<Map<String, dynamic>> moduleDoc) {
    final moduleId = moduleDoc.id;
    final title = moduleDoc.data()['title']?.toString() ?? 'Module';
    return Card(
      child: ExpansionTile(
        title: Text(title),
        subtitle: Text('Module ID: $moduleId'),
        trailing: IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: () => _addLessonDialog(moduleId),
        ),
        children: [
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _db
                .collection('courses')
                .doc(widget.courseId)
                .collection('modules')
                .doc(moduleId)
                .collection('lessons')
                .orderBy('order')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                );
              }
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) return const ListTile(title: Text('No lessons in this module'));

              return ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                onReorder: (oldIndex, newIndex) async {
                  if (newIndex > oldIndex) newIndex--;
                  final items = [...docs];
                  final moved = items.removeAt(oldIndex);
                  items.insert(newIndex, moved);
                  final batch = _db.batch();
                  for (var i = 0; i < items.length; i++) {
                    batch.update(items[i].reference, {'order': i + 1});
                  }
                  await batch.commit();
                },
                itemBuilder: (_, index) {
                  final lesson = docs[index];
                  final data = lesson.data();
                  return ListTile(
                    key: ValueKey(lesson.id),
                    leading: CircleAvatar(child: Text('${data['order'] ?? index + 1}')),
                    title: Text(data['title']?.toString() ?? 'Lesson'),
                    subtitle: Text('${data['type'] ?? 'youtube'} • free: ${data['isFree'] == true ? 'yes' : 'no'}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        await lesson.reference.delete();
                      },
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _addModuleDialog() async {
    final ctrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Module'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Module title')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
        ],
      ),
    );
    if (created == true && ctrl.text.trim().isNotEmpty) {
      final ref = _db.collection('courses').doc(widget.courseId).collection('modules').doc();
      final count = await _db.collection('courses').doc(widget.courseId).collection('modules').count().get();
      await ref.set({
        'title': ctrl.text.trim(),
        'order': (count.count ?? 0) + 1,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _addLessonDialog(String moduleId) async {
    final title = TextEditingController();
    final url = TextEditingController();
    final duration = TextEditingController(text: '10');
    final order = TextEditingController(text: '1');
    final quizId = TextEditingController();

    String type = 'youtube';
    bool isFree = false;
    bool uploadingPdf = false;
    double uploadPercent = 0;
    String? uploadedPdf;
    String? uploadedPdfName;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocalState) => AlertDialog(
          title: const Text('Add Lesson'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, decoration: const InputDecoration(labelText: 'Lesson title')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: type,
                  items: const [
                    DropdownMenuItem(value: 'youtube', child: Text('YouTube')),
                    DropdownMenuItem(value: 'drive', child: Text('Drive')),
                    DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                    DropdownMenuItem(value: 'live', child: Text('Live')),
                    DropdownMenuItem(value: 'quiz', child: Text('Quiz')),
                    DropdownMenuItem(value: 'link', child: Text('External Link/App')),
                  ],
                  onChanged: (v) => setLocalState(() => type = v ?? 'youtube'),
                  decoration: const InputDecoration(labelText: 'Type'),
                ),
                const SizedBox(height: 8),
                if (type == 'link') ...[
                  TextField(
                    controller: url,
                    decoration: const InputDecoration(
                      labelText: 'Web / App Link URL',
                      hintText: 'https://...',
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (type == 'youtube') ...[
                  TextField(
                    controller: url,
                    decoration: const InputDecoration(
                      labelText: 'YouTube Video URL',
                      hintText: 'https://youtube.com/watch?v=...',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        final model = LessonModel(
                          lessonId: '',
                          moduleId: moduleId,
                          courseId: widget.courseId,
                          title: title.text,
                          type: type,
                          youtubeUrl: url.text,
                          driveUrl: null,
                          pdfUrl: null,
                          order: 0,
                          duration: 0,
                          isFree: false,
                        );
                        final id = model.getYoutubeId();
                        showDialog<void>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('YouTube Preview'),
                            content: Text(id == null ? 'Invalid YouTube URL' : 'Detected video ID: $id'),
                            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
                          ),
                        );
                      },
                      icon: const Icon(Icons.preview),
                      label: const Text('Preview'),
                    ),
                  ),
                ],
                if (type == 'drive') ...[
                  TextField(
                    controller: url,
                    decoration: const InputDecoration(
                      labelText: 'Google Drive Video URL',
                      hintText: 'https://drive.google.com/file/d/.../view',
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Make sure file is set to 'Anyone with link can view'",
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ),
                ],
                if (type == 'pdf') ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: uploadingPdf
                          ? null
                          : () async {
                              final pathCtrl = TextEditingController();
                              final pick = await showDialog<String>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Select PDF path'),
                                  content: TextField(
                                    controller: pathCtrl,
                                    decoration: const InputDecoration(
                                      hintText: 'Paste local PDF file path',
                                    ),
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                                    FilledButton(onPressed: () => Navigator.pop(context, pathCtrl.text.trim()), child: const Text('Use Path')),
                                  ],
                                ),
                              );

                              if (pick == null || pick.isEmpty) return;
                              if (!pick.toLowerCase().endsWith('.pdf')) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Please provide a PDF file path')),
                                );
                                return;
                              }

                              setLocalState(() {
                                uploadingPdf = true;
                                uploadPercent = 0;
                              });

                              try {
                                final file = File(pick);
                                if (!await file.exists()) {
                                  throw Exception('File not found');
                                }
                                // Simple visual progress for long uploads.
                                setLocalState(() => uploadPercent = 25);
                                final docId = _db
                                    .collection('courses')
                                    .doc(widget.courseId)
                                    .collection('modules')
                                    .doc(moduleId)
                                    .collection('lessons')
                                    .doc()
                                    .id;
                                final urlValue = await _storage.uploadPDF(file, widget.courseId, docId);
                                setLocalState(() {
                                  uploadPercent = 100;
                                  uploadedPdf = urlValue;
                                  uploadedPdfName = file.uri.pathSegments.isNotEmpty
                                      ? file.uri.pathSegments.last
                                      : 'lesson.pdf';
                                });
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('PDF upload failed: $e')),
                                  );
                                }
                              } finally {
                                setLocalState(() => uploadingPdf = false);
                              }
                            },
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Upload PDF'),
                    ),
                  ),
                  if (uploadingPdf)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2)),
                          const SizedBox(width: 8),
                          Text('${uploadPercent.toStringAsFixed(0)}%'),
                        ],
                      ),
                    ),
                  if (uploadedPdfName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Uploaded: $uploadedPdfName'),
                      ),
                    ),
                ],
                if (type == 'quiz') ...[
                  TextField(
                    controller: quizId,
                    decoration: const InputDecoration(labelText: 'Quiz ID'),
                  ),
                ],
                if (type == 'live') ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('This lesson will link to a scheduled live class.'),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: order,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Order'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: duration,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Duration (minutes)'),
                ),
                SwitchListTile(
                  value: isFree,
                  onChanged: (v) => setLocalState(() => isFree = v),
                  title: const Text('Free preview'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Add')),
          ],
        ),
      ),
    );

    if (ok == true && title.text.trim().isNotEmpty) {
      if (type == 'youtube' &&
          !(url.text.contains('youtube.com') || url.text.contains('youtu.be'))) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid YouTube URL')),
        );
        return;
      }
      if (type == 'drive' && !url.text.contains('drive.google.com')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid Google Drive URL')),
        );
        return;
      }
      if (type == 'pdf' && (uploadedPdf == null || uploadedPdf!.isEmpty)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload a PDF file first')),
        );
        return;
      }

      final doc = _db
          .collection('courses')
          .doc(widget.courseId)
          .collection('modules')
          .doc(moduleId)
          .collection('lessons')
          .doc();
      await doc.set({
        'lessonId': doc.id,
        'moduleId': moduleId,
        'courseId': widget.courseId,
        'title': title.text.trim(),
        'type': type,
        'youtubeUrl': type == 'youtube' ? url.text.trim() : null,
        'driveUrl': type == 'drive' ? url.text.trim() : null,
        'pdfUrl': type == 'pdf' ? uploadedPdf : null,
        'quizId': type == 'quiz' ? quizId.text.trim() : null,
        'order': int.tryParse(order.text.trim()) ?? 1,
        'duration': int.tryParse(duration.text.trim()) ?? 0,
        'isFree': isFree,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
