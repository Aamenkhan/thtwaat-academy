import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class ManageTeachers extends StatefulWidget {
  const ManageTeachers({super.key});

  @override
  State<ManageTeachers> createState() => _ManageTeachersState();
}

class _ManageTeachersState extends State<ManageTeachers> {
  final _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Teachers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTeacherDialog,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Teacher'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _db
            .collection('users')
            .where('role', isEqualTo: 'teacher')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return const Center(child: Text('Unable to load teachers'));
          final teachers = snapshot.data?.docs ?? [];
          if (teachers.isEmpty) return const Center(child: Text('No teachers found'));
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: teachers.length,
            itemBuilder: (_, i) {
              final doc = teachers[i];
              final data = doc.data();
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: (data['photoURL'] ?? '').toString().isNotEmpty
                        ? NetworkImage((data['photoURL'] ?? '').toString())
                        : null,
                    child: (data['photoURL'] ?? '').toString().isNotEmpty
                        ? null
                        : const Icon(Icons.person),
                  ),
                  title: Text(data['name']?.toString() ?? 'Teacher'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['email']?.toString() ?? '-'),
                      const SizedBox(height: 6),
                      FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        future: _db
                            .collection('courses')
                            .where('teacherId', isEqualTo: doc.id)
                            .get(),
                        builder: (_, snap) {
                          final count = snap.data?.docs.length ?? 0;
                          return Text('Total courses: $count');
                        },
                      ),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Switch(
                        value: (data['isActive'] ?? true) as bool,
                        onChanged: (v) => _db
                            .collection('users')
                            .doc(doc.id)
                            .update({'isActive': v}),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.error),
                        onPressed: () async {
                          await _db.collection('users').doc(doc.id).delete();
                          if (mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(const SnackBar(content: Text('Teacher deleted')));
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _addTeacherDialog() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();

    final submit = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Teacher'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 8),
            TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 8),
            TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Create')),
        ],
      ),
    );

    if (submit == true && name.text.trim().isNotEmpty && email.text.trim().isNotEmpty) {
      final doc = _db.collection('users').doc();
      await doc.set({
        'name': name.text.trim(),
        'email': email.text.trim(),
        'phone': phone.text.trim(),
        'role': 'teacher',
        'isActive': true,
        'photoURL': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Teacher profile created')),
        );
      }
    }
  }
}

