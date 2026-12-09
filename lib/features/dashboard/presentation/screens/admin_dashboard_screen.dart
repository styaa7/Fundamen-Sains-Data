import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/services/server_health_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_svg_icon.dart';
import '../../../../core/widgets/bento_shell.dart';
import '../../../admin/presentation/widgets/server_status_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  static final Map<String, Map<String, int>> _statsCacheByUserId = {};
  static ServerHealthReport? _cachedHealthReport;

  Map<String, int> _stats = {
    'students': 0,
    'lecturers': 0,
    'topics': 0,
    'consultations': 0,
  };
  bool _isLoadingStats = true;
  bool _hasCachedData = false;
  ServerHealthReport? _healthReport = _cachedHealthReport;
  bool _isCheckingServers = false;
  SupabaseService? _supabaseService;
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _restoreFromCache();
    _loadStats();
    _checkServers();
    _setupRealtime();
  }

  void _restoreFromCache() {
    final userId = ref.read(authControllerProvider).userProfile?.id;
    if (userId == null) return;
    final cached = _statsCacheByUserId[userId];
    if (cached == null) return;
    _stats = Map<String, int>.from(cached);
    _isLoadingStats = false;
    _hasCachedData = true;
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
    if (!_hasCachedData && mounted) {
      setState(() => _isLoadingStats = true);
    }
    try {
      final res = await ref.read(supabaseServiceProvider).fetchAdminStats();
      final userId = ref.read(authControllerProvider).userProfile?.id;
      if (userId != null) {
        _statsCacheByUserId[userId] = Map<String, int>.from(res);
      }
      if (mounted) {
        setState(() {
          _stats = res;
          _isLoadingStats = false;
          _hasCachedData = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingStats = false);
    }
  }

  Future<void> _checkServers() async {
    if (_isCheckingServers) return;
    if (mounted) {
      setState(() => _isCheckingServers = true);
    }
    try {
      final report = await ref.read(serverHealthServiceProvider).checkAllServers();
      _cachedHealthReport = report;
      if (mounted) {
        setState(() {
          _healthReport = report;
          _isCheckingServers = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isCheckingServers = false);
      }
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _loadStats(),
      _checkServers(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).userProfile;
    final isDesktop = BentoResponsive.isDesktop(context);

    final kpis = [
      BentoKpiCard(
        label: 'Total Mahasiswa',
        value: _isLoadingStats ? '...' : '${_stats['students']}',
        caption: 'Mahasiswa terdaftar',
        icon: Icons.school_outlined,
        accentColor: AppColors.primary,
        accentBackground: AppColors.primaryLight,
        onTap: () => context.go('/admin/users'),
      ),
      BentoKpiCard(
        label: 'Total Dosen',
        value: _isLoadingStats ? '...' : '${_stats['lecturers']}',
        caption: 'Dosen pembimbing',
        icon: Icons.badge_outlined,
        accentColor: AppColors.accent,
        accentBackground: AppColors.accentLight,
        onTap: () => context.go('/admin/users'),
      ),
      BentoKpiCard(
        label: 'Topik Diajukan',
        value: _isLoadingStats ? '...' : '${_stats['topics']}',
        caption: 'Rekapitulasi topik',
        icon: Icons.assignment_outlined,
        accentColor: AppColors.warning,
        accentBackground: AppColors.warningLight,
        onTap: () => context.go('/admin/topics'),
      ),
      BentoKpiCard(
        label: 'Sesi Konsultasi',
        value: _isLoadingStats ? '...' : '${_stats['consultations']}',
        caption: 'Total jadwal tercatat',
        icon: Icons.event_available_outlined,
        svgIcon: AppIcons.calendarCheck,
        accentColor: AppColors.success,
        accentBackground: AppColors.successLight,
        onTap: () => context.go('/admin/theses'),
      ),
    ];

    return BentoShell(
      activeRoute: '/admin/dashboard',
      title: 'Panel Administrator',
      subtitle: user?.email ?? 'admin@skripsiflow.app',
      titleBadge: const BentoPillBadge(
        label: 'Admin Akademik',
        color: AppColors.primary,
        backgroundColor: AppColors.primaryLight,
      ),
      mobileActions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () async {
                await ref.read(authControllerProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              child: Container(
                width: 36,
                height: 36,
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
      onRefresh: _refreshAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Statistik Sistem Skripsi',
            style: AppTheme.displayFont(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.slate900,
            ),
          ),
          const SizedBox(height: 12),
          if (isDesktop)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < kpis.length; i++) ...[
                    if (i > 0) const SizedBox(width: 16),
                    Expanded(
                      child: kpis[i]
                          .animate()
                          .fadeIn(delay: (i * 45).ms, duration: 240.ms)
                          .slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic),
                    ),
                  ],
                ],
              ),
            )
          else
            Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: kpis[0]),
                      const SizedBox(width: 12),
                      Expanded(child: kpis[1]),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: kpis[2]),
                      const SizedBox(width: 12),
                      Expanded(child: kpis[3]),
                    ],
                  ),
                ),
              ],
            ),
          const SizedBox(height: 24),
          Text(
            'Pemantauan Infrastruktur Server',
            style: AppTheme.displayFont(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.slate900,
            ),
          ),
          const SizedBox(height: 12),
          ServerStatusMonitorCard(
            report: _healthReport,
            isChecking: _isCheckingServers,
            onRefresh: _checkServers,
          ).animate().fadeIn(delay: 110.ms, duration: 240.ms),
          const SizedBox(height: 24),
          Text(
            'Manajemen Master Data',
            style: AppTheme.displayFont(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.slate900,
            ),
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
                  subtitle: 'Verifikasi pendaftaran KTM/Kartu Dosen, lihat data akun, atau kelola pengguna',
                  onTap: () => context.go('/admin/users'),
                ),
                const Divider(height: 1, color: AppColors.border),
                _AdminMenuRow(
                  icon: Icons.folder_copy_outlined,
                  color: AppColors.warning,
                  title: 'Rekapitulasi Pengajuan Topik',
                  subtitle: 'Review seluruh usulan topik mahasiswa & calon pembimbing',
                  onTap: () => context.go('/admin/topics'),
                ),
                const Divider(height: 1, color: AppColors.border),
                _AdminMenuRow(
                  icon: Icons.analytics_outlined,
                  svgIcon: AppIcons.flagCheckered,
                  color: AppColors.success,
                  title: 'Monitoring Laju Kelulusan Skripsi',
                  subtitle: 'Laporan progress mahasiswa & 8 tahapan skripsi',
                  onTap: () => context.go('/admin/theses'),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 140.ms, duration: 260.ms),
        ],
      ),
    );
  }
}

class _AdminMenuRow extends StatelessWidget {
  final IconData icon;
  final String? svgIcon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminMenuRow({
    required this.icon,
    this.svgIcon,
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
              child: svgIcon != null
                  ? Center(child: AppSvgIcon(svgIcon!, size: 20, color: color))
                  : Icon(icon, size: 20, color: color),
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
