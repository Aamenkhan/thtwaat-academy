import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';

final _unreadCountProvider = StreamProvider<int>((ref) {
  final user = AuthService().getCurrentUser();
  if (user == null) return Stream.value(0);
  return NotificationService().getUnreadCount(user.uid);
});

final _notificationsProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final user = AuthService().getCurrentUser();
  if (user == null) return Stream.value([]);
  return NotificationService().getNotifications(user.uid);
});

class NotificationBadge extends ConsumerWidget {
  const NotificationBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(_unreadCountProvider).maybeWhen(
        data: (c) => c, orElse: () => 0);

    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () => _showNotificationsSheet(context, ref),
        ),
        if (count > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                  color: AppColors.error, shape: BoxShape.circle),
              constraints:
                  const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                count > 99 ? '99+' : count.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }

  void _showNotificationsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ProviderScope(
        parent: ProviderScope.containerOf(context),
        child: _NotificationsSheet(ref: ref),
      ),
    );
  }
}

class _NotificationsSheet extends StatelessWidget {
  final WidgetRef ref;
  const _NotificationsSheet({required this.ref});

  @override
  Widget build(BuildContext context) {
    final notifAsync = ref.watch(_notificationsProvider);
    final user = AuthService().getCurrentUser();

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      expand: false,
      builder: (_, ctrl) => Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Notifications',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary)),
                TextButton(
                  onPressed: () async {
                    if (user != null) {
                      await NotificationService()
                          .markAllAsRead(user.uid);
                    }
                  },
                  child: const Text('Mark all read',
                      style: TextStyle(
                          color: AppColors.primary, fontSize: 12)),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: notifAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (notifs) {
                if (notifs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.notifications_none,
                            size: 56, color: AppColors.textHint),
                        SizedBox(height: 12),
                        Text('No notifications yet',
                            style: TextStyle(
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  controller: ctrl,
                  itemCount: notifs.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final n = notifs[i];
                    final isRead = n['isRead'] as bool? ?? false;
                    final dynamic ts = n['createdAt'];
                    DateTime? createdAt;
                    try {
                      createdAt = ts?.toDate() as DateTime?;
                    } catch (_) {}
                    final timeStr = createdAt != null
                        ? timeago.format(createdAt)
                        : '';

                    return InkWell(
                      onTap: () async {
                        if (!isRead) {
                          await NotificationService()
                              .markAsRead(n['id'] as String);
                        }
                      },
                      child: Container(
                        color: isRead
                            ? Colors.transparent
                            : AppColors.primary.withOpacity(0.04),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 14),
                        child: Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary
                                    .withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                  Icons.notifications_outlined,
                                  color: AppColors.primary,
                                  size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      n['title'] as String? ?? '',
                                      style: TextStyle(
                                          fontWeight: isRead
                                              ? FontWeight.normal
                                              : FontWeight.bold,
                                          fontSize: 14,
                                          color: AppColors
                                              .textPrimary)),
                                  const SizedBox(height: 3),
                                  Text(
                                      n['body'] as String? ?? '',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors
                                              .textSecondary),
                                      maxLines: 2,
                                      overflow:
                                          TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Text(timeStr,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textHint)),
                                ],
                              ),
                            ),
                            if (!isRead)
                              Container(
                                width: 8,
                                height: 8,
                                margin:
                                    const EdgeInsets.only(top: 4),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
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
