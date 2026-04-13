import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';

class ManagePayments extends StatefulWidget {
  const ManagePayments({super.key});

  @override
  State<ManagePayments> createState() => _ManagePaymentsState();
}

class _ManagePaymentsState extends State<ManagePayments> {
  final _db = FirebaseFirestore.instance;
  DateTimeRange? _range;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs ');
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Payments')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickRange,
                    icon: const Icon(Icons.date_range),
                    label: Text(_range == null
                        ? 'Filter by date range'
                        : '${DateFormat('dd MMM').format(_range!.start)} - ${DateFormat('dd MMM').format(_range!.end)}'),
                  ),
                ),
                if (_range != null)
                  IconButton(
                    onPressed: () => setState(() => _range = null),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _db.collection('payments').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) return const Center(child: Text('Failed to load payments'));

                var docs = snapshot.data?.docs ?? [];
                if (_range != null) {
                  docs = docs.where((d) {
                    final ts = d.data()['createdAt'];
                    if (ts is! Timestamp) return false;
                    final dt = ts.toDate();
                    return !dt.isBefore(_range!.start) &&
                        !dt.isAfter(_range!.end.add(const Duration(days: 1)));
                  }).toList();
                }

                final revenue = docs
                    .where((d) => d.data()['status'] == 'success')
                    .fold<double>(0, (s, d) => s + ((d.data()['amount'] ?? 0).toDouble()));

                return ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Card(
                      color: AppColors.primary,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total Revenue', style: TextStyle(color: Colors.white70)),
                            const SizedBox(height: 6),
                            Text(currency.format(revenue),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...docs.map((doc) {
                      final data = doc.data();
                      final status = (data['status'] ?? 'pending').toString();
                      final color = status == 'success'
                          ? AppColors.success
                          : status == 'failed'
                              ? AppColors.error
                              : Colors.orange;
                      return Card(
                        child: ListTile(
                          title: Text(data['studentName']?.toString() ?? 'Student'),
                          subtitle: Text('${data['courseName'] ?? 'Course'}\n${_date(data['createdAt'])}'),
                          isThreeLine: true,
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(currency.format((data['amount'] ?? 0).toDouble()),
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(status,
                                    style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    if (docs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: Text('No payments found')),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _range,
    );
    if (range != null) setState(() => _range = range);
  }

  String _date(dynamic value) {
    if (value is Timestamp) return DateFormat('dd MMM yyyy').format(value.toDate());
    return '-';
  }
}

