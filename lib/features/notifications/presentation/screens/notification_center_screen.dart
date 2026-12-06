import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';

class NotificationCenterScreen extends ConsumerStatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  ConsumerState<NotificationCenterScreen> createState() => _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends ConsumerState<NotificationCenterScreen> {
  late final List<Map<String, dynamic>> _notifications = [
    {
      'title': 'Jadwal Konsultasi Dikonfirmasi',
      'message': 'Dosen pembimbing Dr. Ir. Hendra Wijaya mengonfirmasi jadwal bimbingan pada 10 Des 2026, 10:00 WIB.',
      'time': '10 menit yang lalu',
      'is_read': false,
      'icon': Icons.event_available_rounded,
      'color': AppColors.success,
    },
    {
      'title': 'Topik Skripsi Disetujui',
      'message': 'Pengajuan topik "Klasifikasi Citra Rontgen Paru-Paru..." telah disetujui. Tahap Proposal kini aktif.',
      'time': '2 jam yang lalu',
      'is_read': false,
      'icon': Icons.check_circle_outline_rounded,
      'color': AppColors.primary,
    },
    {
      'title': 'Catatan Konsultasi Baru',
      'message': 'Dosen telah menambahkan catatan dan tugas untuk sesi bimbingan Bab III Metodologi Penelitian.',
      'time': '1 hari yang lalu',
      'is_read': true,
      'icon': Icons.rate_review_outlined,
      'color': AppColors.slate500,
    },
  ];

  void _markAllAsRead() {
    setState(() {
      for (final item in _notifications) {
        item['is_read'] = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = _notifications.any((n) => n['is_read'] == false);

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text('Pusat Notifikasi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: hasUnread ? _markAllAsRead : null,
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
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final notif = _notifications[index];
          final isRead = notif['is_read'] as bool;
          final iconColor = notif['color'] as Color;

          return AppCard(
            onTap: isRead
                ? null
                : () => setState(() => notif['is_read'] = true),
            backgroundColor: isRead ? AppColors.white : AppColors.primaryLight.withValues(alpha: 0.45),
            border: isRead
                ? null
                : Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(notif['icon'] as IconData, size: 20, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              notif['title'] as String,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isRead ? FontWeight.w600 : FontWeight.w700,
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
                        notif['message'] as String,
                        style: const TextStyle(fontSize: 12, color: AppColors.slate600, height: 1.45),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        notif['time'] as String,
                        style: const TextStyle(fontSize: 11, color: AppColors.slate400),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
