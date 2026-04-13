import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/course_model.dart';
import '../../../services/course_service.dart';

class CreateCourse extends StatefulWidget {
  const CreateCourse({super.key});

  @override
  State<CreateCourse> createState() => _CreateCourseState();
}

class _CreateCourseState extends State<CreateCourse> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _discount = TextEditingController();
  String _category = 'Programming';
  XFile? _thumbnail;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _discount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Course')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Course title'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Title is required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Description'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Description is required' : null,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _category,
              items: const [
                DropdownMenuItem(value: 'Programming', child: Text('Programming')),
                DropdownMenuItem(value: 'Design', child: Text('Design')),
                DropdownMenuItem(value: 'Business', child: Text('Business')),
              ],
              onChanged: (v) => setState(() => _category = v ?? 'Programming'),
              decoration: const InputDecoration(labelText: 'Category'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Price'),
                    validator: (v) => double.tryParse(v ?? '') == null ? 'Enter valid price' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _discount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Discount price'),
                    validator: (v) {
                      if ((v ?? '').isEmpty) return null;
                      return double.tryParse(v ?? '') == null ? 'Invalid value' : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _pickThumbnail,
              icon: const Icon(Icons.upload_file),
              label: Text(_thumbnail == null ? 'Upload thumbnail' : _thumbnail!.name),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Create Course'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickThumbnail() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null) setState(() => _thumbnail = image);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final teacherName = FirebaseAuth.instance.currentUser?.displayName ?? 'Teacher';
      final courseId = FirebaseFirestore.instance.collection('courses').doc().id;

      String thumbnailUrl = '';
      if (_thumbnail != null) {
        final ref = FirebaseStorage.instance.ref('course_thumbnails/$courseId.jpg');
        if (kIsWeb) {
          await ref.putData(await _thumbnail!.readAsBytes());
        } else {
          await ref.putFile(File(_thumbnail!.path));
        }
        thumbnailUrl = await ref.getDownloadURL();
      }

      final course = CourseModel(
        courseId: courseId,
        title: _title.text.trim(),
        description: _description.text.trim(),
        teacherId: uid,
        teacherName: teacherName,
        thumbnail: thumbnailUrl,
        category: _category,
        price: double.parse(_price.text.trim()),
        discountPrice: _discount.text.trim().isEmpty ? 0 : double.parse(_discount.text.trim()),
        isPublished: false,
        totalStudents: 0,
        createdAt: DateTime.now(),
      );

      await CourseService().createCourse(course);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Course created')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create course: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

