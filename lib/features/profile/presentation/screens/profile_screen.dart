import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/user_role.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bento_shell.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  IconData _roleIcon(UserRole? role) {
    switch (role) {
      case UserRole.dosen:
        return Icons.badge_outlined;
      case UserRole.admin:
        return Icons.admin_panel_settings_outlined;
      case UserRole.mahasiswa:
      default:
        return Icons.school_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).userProfile;

    final activeHomeRoute = user?.role == UserRole.dosen
        ? '/lecturer/dashboard'
        : (user?.role == UserRole.admin ? '/admin/dashboard' : '/student/dashboard');

    return BentoShell(
      activeRoute: activeHomeRoute,
      title: 'Profil Pengguna',
      subtitle: 'Informasi identitas akademik & sesi akun',
      showBottomNav: false,
      showBackOnMobile: true,
      desktopMaxWidth: 720,
      child: Column(
        children: [
            // Avatar & Name Card
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person_rounded, size: 48, color: AppColors.primary),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user?.fullName ?? 'Nama Pengguna',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.slate900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.email ?? 'email@kampus.ac.id',
                      style: const TextStyle(fontSize: 13, color: AppColors.slate500),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_roleIcon(user?.role), size: 13, color: AppColors.primary),
                          const SizedBox(width: 5),
                          Text(
                            user?.role.displayName ?? 'Mahasiswa',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Profile Details
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  _ProfileItem(
                    label: user?.role == UserRole.dosen
                        ? 'NIDN / NIP'
                        : 'Nomor Induk (NIM/NIDN)',
                    value: user?.identifierNumber ?? '-',
                  ),
                  if (user?.role == UserRole.mahasiswa) ...[
                    const Divider(height: 1, color: AppColors.slate100),
                    _ProfileItem(
                      label: 'Fakultas',
                      value: (user?.faculty?.isNotEmpty ?? false)
                          ? user!.faculty!
                          : '-',
                    ),
                    const Divider(height: 1, color: AppColors.slate100),
                    _ProfileItem(
                      label: 'Program Studi',
                      value: (user?.studyProgram?.isNotEmpty ?? false)
                          ? user!.studyProgram!
                          : '-',
                    ),
                    const Divider(height: 1, color: AppColors.slate100),
                    _ProfileItem(
                      label: 'Angkatan',
                      value: (user?.academicYear?.isNotEmpty ?? false)
                          ? user!.academicYear!
                          : '-',
                    ),
                  ] else if (user?.role == UserRole.dosen) ...[
                    const Divider(height: 1, color: AppColors.slate100),
                    _ProfileItem(
                      label: 'Departemen / Prodi',
                      value: (user?.department?.isNotEmpty ?? false)
                          ? user!.department!
                          : '-',
                    ),
                  ],
                  const Divider(height: 1, color: AppColors.slate100),
                  _ProfileItem(
                    label: 'Nomor WhatsApp',
                    value: (user?.phoneNumber?.isNotEmpty ?? false)
                        ? user!.phoneNumber!
                        : '-',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Logout Button
            AppButton(
              label: 'Keluar dari Akun (Logout)',
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    title: const Text('Konfirmasi Keluar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    content: const Text(
                      'Apakah Anda yakin ingin keluar dari aplikasi SkripsiFlow?',
                      style: TextStyle(fontSize: 13, color: AppColors.slate600),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: AppColors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Keluar'),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await ref.read(authControllerProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                }
              },
              type: ButtonType.danger,
              isFullWidth: true,
              icon: Icons.logout_rounded,
            ),
          ],
      ),
    );
  }
}

class _ProfileItem extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate900),
            ),
          ),
        ],
      ),
    );
  }
}
