import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/live_class_model.dart';

class LiveClassList extends StatelessWidget {
  const LiveClassList({super.key});

  Future<void> _launchUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final _db = FirebaseFirestore.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Live Classes & Seminars')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _db
            .collection('liveClasses')
            .where('scheduledAt', isGreaterThanOrEqualTo: Timestamp.fromDate(DateTime.now().subtract(const Duration(hours: 2))))
            .orderBy('scheduledAt', descending: false)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error loading events: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.event_busy, size: 60, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No upcoming live classes or seminars.', style: TextStyle(fontSize: 16, color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final model = LiveClassModel.fromFirestore(data, docs[index].id);
              final isSeminar = model.type == 'seminar';
              final isLiveNow = model.scheduledAt.isBefore(DateTime.now()) && 
                                model.scheduledAt.isAfter(DateTime.now().subtract(const Duration(hours: 1)));

              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (model.imageUrl.isNotEmpty)
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                        child: Image.network(model.imageUrl, height: 160, fit: BoxFit.cover),
                      )
                    else
                      Container(
                        height: 120,
                        decoration: BoxDecoration(
                          color: isSeminar ? Colors.purple.shade100 : Colors.blue.shade100,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                        ),
                        child: Icon(
                          isSeminar ? Icons.campaign : Icons.live_tv, 
                          size: 60, 
                          color: isSeminar ? Colors.purple : Colors.blue
                        ),
                      ),
                    
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isSeminar ? Colors.purple.shade50 : Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isSeminar ? 'SEMINAR' : 'LIVE CLASS',
                                  style: TextStyle(
                                    fontSize: 12, 
                                    fontWeight: FontWeight.bold,
                                    color: isSeminar ? Colors.purple : Colors.blue
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (isLiveNow)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('LIVE NOW', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                                )
                              else
                                Text(
                                  DateFormat('MMM dd • hh:mm a').format(model.scheduledAt),
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(model.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text(model.description, style: TextStyle(color: Colors.grey.shade700)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const CircleAvatar(radius: 12, child: Icon(Icons.person, size: 14)),
                              const SizedBox(width: 8),
                              Text('By ${model.teacherName}', style: const TextStyle(fontWeight: FontWeight.w500)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _launchUrl(model.meetingLink),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isLiveNow ? Colors.red : Theme.of(context).primaryColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              icon: Icon(isLiveNow ? Icons.sensors : Icons.event),
                              label: Text(isLiveNow ? 'Join Meeting Now' : 'Join Link'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
