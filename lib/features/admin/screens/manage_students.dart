import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ManageStudents extends StatefulWidget {
  const ManageStudents({super.key});

  @override
  State<ManageStudents> createState() => _ManageStudentsState();
}

class _ManageStudentsState extends State<ManageStudents> {
  final _db = FirebaseFirestore.instance;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Students')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search by name/email',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _db
                  .collection('users')
                  .where('role', isEqualTo: 'student')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) return const Center(child: Text('Unable to load students'));
                final q = _searchCtrl.text.toLowerCase();
                final students = (snapshot.data?.docs ?? []).where((doc) {
                  final data = doc.data();
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  final email = (data['email'] ?? '').toString().toLowerCase();
                  return q.isEmpty || name.contains(q) || email.contains(q);
                }).toList();
                if (students.isEmpty) return const Center(child: Text('No students found'));

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: students.length,
                  itemBuilder: (_, i) {
                    final doc = students[i];
                    final data = doc.data();
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person)),
                        title: Text(data['name']?.toString() ?? 'Student'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data['email']?.toString() ?? '-'),
                            Text(data['phone']?.toString() ?? '-'),
                            FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                              future: _db
                                  .collection('enrollments')
                                  .where('studentId', isEqualTo: doc.id)
                                  .get(),
                              builder: (_, snap) {
                                final count = snap.data?.docs.length ?? 0;
                                return Text('Enrolled courses: $count');
                              },
                            ),
                            Text('Joined: ${_date(data['createdAt'])}'),
                          ],
                        ),
                        trailing: Switch(
                          value: (data['isActive'] ?? true) as bool,
                          onChanged: (v) => _db.collection('users').doc(doc.id).update({'isActive': v}),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _date(dynamic val) {
    if (val is Timestamp) return DateFormat('dd MMM yyyy').format(val.toDate());
    return '-';
  }
}

