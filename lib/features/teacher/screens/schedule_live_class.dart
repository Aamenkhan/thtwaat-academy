import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../models/live_class_model.dart';
import 'package:intl/intl.dart';

class ScheduleLiveClass extends StatefulWidget {
  const ScheduleLiveClass({super.key});

  @override
  State<ScheduleLiveClass> createState() => _ScheduleLiveClassState();
}

class _ScheduleLiveClassState extends State<ScheduleLiveClass> {
  final _db = FirebaseFirestore.instance;
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _linkCtrl = TextEditingController();
  final _imageCtrl = TextEditingController();
  DateTime _scheduledAt = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _time = TimeOfDay.now();
  String _type = 'live_class'; // live_class or seminar
  bool _isLoading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _linkCtrl.dispose();
    _imageCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _scheduledAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    
    final t = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (t == null) return;

    setState(() {
      _scheduledAt = DateTime(d.year, d.month, d.day, t.hour, t.minute);
      _time = t;
    });
  }

  Future<void> _saveLiveClass() async {
    if (_titleCtrl.text.isEmpty || _linkCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Title and link are required')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final docRef = _db.collection('liveClasses').doc();
      final model = LiveClassModel(
        id: docRef.id,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        teacherId: user?.uid ?? '',
        teacherName: user?.displayName ?? 'Teacher',
        scheduledAt: _scheduledAt,
        meetingLink: _linkCtrl.text.trim(),
        type: _type,
        status: 'upcoming',
        imageUrl: _imageCtrl.text.trim(),
      );

      await docRef.set(model.toMap());
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Scheduled successfully!')));
        _titleCtrl.clear();
        _descCtrl.clear();
        _linkCtrl.clear();
        _imageCtrl.clear();
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Schedule Live Class / Seminar')),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Create New Event', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _type,
                        items: const [
                          DropdownMenuItem(value: 'live_class', child: Text('Live Class')),
                          DropdownMenuItem(value: 'seminar', child: Text('Seminar / Webinar')),
                        ],
                        onChanged: (v) => setState(() => _type = v!),
                        decoration: const InputDecoration(labelText: 'Event Type', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _titleCtrl,
                        decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _descCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _linkCtrl,
                        decoration: const InputDecoration(labelText: 'Meeting Link (Zoom/Meet/Youtube)', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _imageCtrl,
                        decoration: const InputDecoration(labelText: 'Thumbnail Image URL (Optional)', border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Scheduled Time'),
                        subtitle: Text(DateFormat('MMM dd, yyyy - hh:mm a').format(_scheduledAt)),
                        trailing: ElevatedButton(
                          onPressed: _pickDateTime,
                          child: const Text('Change'),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveLiveClass,
                          child: _isLoading 
                            ? const CircularProgressIndicator() 
                            : const Text('Schedule Event', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _db.collection('liveClasses').where('teacherId', isEqualTo: uid).orderBy('scheduledAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) return const Center(child: Text('No scheduled events.'));

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data();
                    final model = LiveClassModel.fromFirestore(data, docs[index].id);
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: model.type == 'seminar' ? Colors.purple : Colors.blue,
                          child: Icon(model.type == 'seminar' ? Icons.campaign : Icons.live_tv, color: Colors.white),
                        ),
                        title: Text(model.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormat('MMM dd, yyyy - hh:mm a').format(model.scheduledAt)),
                            Text('Status: ${model.status.toUpperCase()} • Type: ${model.type}'),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await _db.collection('liveClasses').doc(model.id).delete();
                          },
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
}
