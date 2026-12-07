import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  Map<String, int> _stats = {
    'students': 0,
    'lecturers': 0,
    'topics': 0,
    'consultations': 0,
  };
  bool _isLoadingStats = true;
  SupabaseService? _supabaseService;
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _setupRealtime();
  }

  void _setupRealtime() {
    _supabaseService = ref.read(supabaseServiceProvider);
    _realtimeChannel = _supabaseService!.subscribeToTables(
      channelName: 'realtime-admin-dashboard',
      tables: [
        'profiles',
        'registration_requests',
        'topic_submissions',
        'consultations',
      ],
      onChange: () {
        if (mounted) _loadStats();
      },
    );
  }

  @override
  void dispose() {
    _supabaseService?.removeRealtimeChannel(_realtimeChannel);
    super.dispose();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoadingStats = true);
    try {
      final res = await ref.read(supabaseServiceProvider).fetchAdminStats();
      if (mounted) {
        setState(() {
          _stats = res;
          _isLoadingStats = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).userProfile;

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Panel Administrator', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text(user?.email ?? 'admin@kampus.ac.id', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  await ref.read(authControllerProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(Icons.logout_rounded, size: 18, color: AppColors.danger),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Statistik Sistem Skripsi',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.75,
                children: [
                  _AdminStatCard(
                    title: 'Total Mahasiswa',
                    count: _isLoadingStats ? '...' : '${_stats['students']}',
                    icon: Icons.school_outlined,
                    color: AppColors.primary,
                    onTap: () async {
                      await context.push('/admin/users');
                      _loadStats();
                    },
                  ),
                  _AdminStatCard(
                    title: 'Total Dosen',
                    count: _isLoadingStats ? '...' : '${_stats['lecturers']}',
                    icon: Icons.badge_outlined,
                    color: AppColors.accent,
                    onTap: () async {
                      await context.push('/admin/users');
                      _loadStats();
                    },
                  ),
                  _AdminStatCard(
                    title: 'Topik Diajukan',
                    count: _isLoadingStats ? '...' : '${_stats['topics']}',
                    icon: Icons.assignment_outlined,
                    color: AppColors.warning,
                    onTap: () async {
                      await context.push('/admin/topics');
                      _loadStats();
                    },
                  ),
                  _AdminStatCard(
                    title: 'Sesi Konsultasi',
                    count: _isLoadingStats ? '...' : '${_stats['consultations']}',
                    icon: Icons.event_available_outlined,
                    color: AppColors.success,
                    onTap: () async {
                      await context.push('/admin/theses');
                      _loadStats();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'Manajemen Master Data',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900),
              ),
              const SizedBox(height: 12),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _AdminMenuRow(
                      icon: Icons.people_alt_outlined,
                      color: AppColors.primary,
                      title: 'Kelola Data Mahasiswa & Dosen',
                      subtitle: 'Lihat data akun, ubah profil, atau kelola pengguna',
                      onTap: () async {
                        await context.push('/admin/users');
                        _loadStats();
                      },
                    ),
                    const Divider(height: 1, color: AppColors.slate100),
                    _AdminMenuRow(
                      icon: Icons.folder_copy_outlined,
                      color: AppColors.warning,
                      title: 'Rekapitulasi Pengajuan Topik',
                      subtitle: 'Review seluruh usulan topik mahasiswa & calon pembimbing',
                      onTap: () async {
                        await context.push('/admin/topics');
                        _loadStats();
                      },
                    ),
                    const Divider(height: 1, color: AppColors.slate100),
                    _AdminMenuRow(
                      icon: Icons.analytics_outlined,
                      color: AppColors.success,
                      title: 'Monitoring Laju Kelulusan Skripsi',
                      subtitle: 'Laporan progress mahasiswa & 8 tahapan skripsi',
                      onTap: () async {
                        await context.push('/admin/theses');
                        _loadStats();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  final String title;
  final String count;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _AdminStatCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              Text(
                count,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.slate900,
                ),
              ),
            ],
          ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.slate600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminMenuRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminMenuRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.slate500,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.slate400),
          ],
        ),
      ),
    );
  }
}
