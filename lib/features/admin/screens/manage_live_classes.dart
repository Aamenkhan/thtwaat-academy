import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/live_class_model.dart';

final _allLiveClassesProvider =
    StreamProvider<List<LiveClassModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('liveClasses')
      .orderBy('scheduledAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(LiveClassModel.fromFirestore).toList());
});

class ManageLiveClasses extends ConsumerStatefulWidget {
  const ManageLiveClasses({super.key});

  @override
  ConsumerState<ManageLiveClasses> createState() =>
      _ManageLiveClassesState();
}

class _ManageLiveClassesState extends ConsumerState<ManageLiveClasses> {
  String _filterStatus = 'All';
  String _searchQuery = '';
  final _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(_allLiveClassesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Live Classes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  onChanged: (v) =>
                      setState(() => _searchQuery = v),
                  decoration: const InputDecoration(
                    hintText: 'Search by title or teacher...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'upcoming', 'live', 'completed']
                        .map((s) => Padding(
                              padding:
                                  const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(s == 'All'
                                    ? 'All'
                                    : s[0].toUpperCase() +
                                        s.substring(1)),
                                selected: _filterStatus == s,
                                selectedColor:
                                    AppColors.primary.withOpacity(0.15),
                                labelStyle: TextStyle(
                                    color: _filterStatus == s
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                    fontWeight: _filterStatus == s
                                        ? FontWeight.w600
                                        : FontWeight.normal),
                                onSelected: (_) =>
                                    setState(() => _filterStatus = s),
                              ),
                            ))
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: classesAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (classes) {
                final filtered = classes.where((c) {
                  final matchSearch = c.title
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase()) ||
                      c.teacherName
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase());
                  final matchStatus = _filterStatus == 'All' ||
                      c.status == _filterStatus;
                  return matchSearch && matchStatus;
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('No classes found',
                        style: TextStyle(
                            color: AppColors.textSecondary)),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) =>
                      _AdminLiveClassCard(
                    liveClass: filtered[i],
                    onCancel: () =>
                        _cancelClass(filtered[i].classId),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelClass(String classId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Class'),
        content: const Text('Are you sure you want to cancel this class?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Cancel Class',
                  style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirm != true) return;
    await _db
        .collection('liveClasses')
        .doc(classId)
        .update({'status': 'completed'});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Class cancelled')),
      );
    }
  }
}

class _AdminLiveClassCard extends StatelessWidget {
  final LiveClassModel liveClass;
  final VoidCallback onCancel;
  const _AdminLiveClassCard(
      {required this.liveClass, required this.onCancel});

  Color get _statusColor {
    switch (liveClass.status) {
      case 'live':
        return AppColors.error;
      case 'completed':
        return AppColors.textSecondary;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('EEE, MMM d • hh:mm a')
        .format(liveClass.scheduledAt);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.videocam_outlined,
                    color: AppColors.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(liveClass.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: _statusColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    liveClass.status[0].toUpperCase() +
                        liveClass.status.substring(1),
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: _statusColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.person_outline,
                    size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(liveClass.teacherName,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary)),
                const SizedBox(width: 12),
                const Icon(Icons.calendar_today_outlined,
                    size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(dateStr,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time_outlined,
                    size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text('${liveClass.duration} min',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary)),
                const Spacer(),
                if (liveClass.status == 'upcoming')
                  TextButton.icon(
                    onPressed: onCancel,
                    icon: const Icon(Icons.cancel_outlined,
                        size: 14, color: AppColors.error),
                    label: const Text('Cancel',
                        style: TextStyle(
                            color: AppColors.error, fontSize: 12)),
                    style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
