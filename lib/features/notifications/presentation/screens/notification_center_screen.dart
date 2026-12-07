import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bento_shell.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../../core/models/user_role.dart';
import '../controllers/notification_controller.dart';

class NotificationCenterScreen extends ConsumerStatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  ConsumerState<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

class _NotificationCenterScreenState
    extends ConsumerState<NotificationCenterScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(notificationsControllerProvider.notifier).loadNotifications();
      }
    });
  }

  ({IconData icon, Color color}) _styleForType(String type) {
    final t = type.toUpperCase();
    if (t.contains('CONSULTATION')) {
      return (icon: Icons.event_available_rounded, color: AppColors.success);
    }
    if (t.contains('TOPIC') || t.contains('APPROV')) {
      return (icon: Icons.check_circle_outline_rounded, color: AppColors.primary);
    }
    if (t.contains('REJECT')) {
      return (icon: Icons.error_outline_rounded, color: AppColors.danger);
    }
    return (icon: Icons.notifications_none_rounded, color: AppColors.slate600);
  }

  @override
  Widget build(BuildContext context) {
    final notifState = ref.watch(notificationsControllerProvider);
    final items = notifState.items;
    final hasUnread = notifState.unreadCount > 0;

    final role = ref.watch(authControllerProvider).role;
    final activeHomeRoute = role == UserRole.dosen
        ? '/lecturer/dashboard'
        : (role == UserRole.admin ? '/admin/dashboard' : '/student/dashboard');

    return BentoShell(
      activeRoute: activeHomeRoute,
      title: 'Pusat Notifikasi',
      subtitle: 'Pemberitahuan pengajuan topik, jadwal bimbingan, dan progres skripsi',
      showBottomNav: false,
      showBackOnMobile: true,
      useScrollView: false,
      desktopMaxWidth: 820,
      actions: [
        TextButton(
          onPressed: hasUnread
              ? () => ref
                  .read(notificationsControllerProvider.notifier)
                  .markAllAsRead()
              : null,
          child: Text(
            'Tandai Dibaca',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: hasUnread ? AppColors.primary : AppColors.slate400,
            ),
          ),
        ),
      ],
      child: notifState.isLoading && items.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: LoadingShimmer(),
            )
          : RefreshIndicator(
              onRefresh: () => ref
                  .read(notificationsControllerProvider.notifier)
                  .loadNotifications(),
              color: AppColors.primary,
              child: items.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 80),
                        EmptyStateView(
                          title: 'Belum Ada Notifikasi',
                          description:
                              'Pemberitahuan mengenai topik, konsultasi, dan progres skripsi akan muncul di sini.',
                          icon: Icons.notifications_off_outlined,
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final notif = items[index];
                        final isRead = notif.isRead;
                        final style = _styleForType(notif.type);

                        return AppCard(
                          onTap: isRead
                              ? null
                              : () => ref
                                  .read(notificationsControllerProvider.notifier)
                                  .markAsRead(notif.id),
                          backgroundColor: isRead
                              ? AppColors.white
                              : AppColors.primaryLight.withValues(alpha: 0.45),
                          border: isRead
                              ? null
                              : Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.22),
                                ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: style.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  style.icon,
                                  size: 20,
                                  color: style.color,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            notif.title,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: isRead
                                                  ? FontWeight.w600
                                                  : FontWeight.w700,
                                              color: AppColors.slate900,
                                            ),
                                          ),
                                        ),
                                        if (!isRead) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: AppColors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      notif.message,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.slate600,
                                        height: 1.45,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      AppDateFormat.formatDateTime(
                                        notif.createdAt.toLocal(),
                                      ),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.slate400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
