import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/user_role.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/double_back_exit_scope.dart';
import '../../../../core/widgets/skripsiflow_logo.dart';
import '../controllers/auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _selectedDemoRole;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(authControllerProvider.notifier).login(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );

    if (success && mounted) {
      _navigateByRole(ref.read(authControllerProvider).role);
    }
  }

  void _navigateByRole(UserRole? role) {
    switch (role) {
      case UserRole.mahasiswa:
        context.go('/student/dashboard');
        break;
      case UserRole.dosen:
        context.go('/lecturer/dashboard');
        break;
      case UserRole.admin:
        context.go('/admin/dashboard');
        break;
      default:
        context.go('/login');
    }
  }

  Future<void> _handleGoogleLogin() async {
    await ref.read(authControllerProvider.notifier).loginWithGoogle();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (!mounted || next.isLoading) return;
      if (next.isAuthenticated) {
        _navigateByRole(next.role);
      } else if (next.needsRegistration) {
        context.go('/register/google');
      }
    });

    final authState = ref.watch(authControllerProvider);

    return DoubleBackExitScope(
      child: Scaffold(
        backgroundColor: AppColors.slate50,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 28.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: AppCard(
                padding: const EdgeInsets.all(24),
                borderRadius: 20,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Brand Header Lockup
                      Row(
                        children: [
                          const SkripsiFlowLogo(size: 46, borderRadius: 13),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SkripsiFlow',
                                  style: AppTheme.displayFont(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.slate900,
                                  ),
                                ),
                                const Text(
                                  'Portal Bimbingan Skripsi',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.slate500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Selamat Datang di SkripsiFlow',
                        style: AppTheme.displayFont(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Masuk untuk mengelola bimbingan, jadwal konsultasi, dan progress skripsi mahasiswa & dosen.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.slate600,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 24),

                    if (authState.errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, size: 18, color: AppColors.danger),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                authState.errorMessage!,
                                style: const TextStyle(fontSize: 12, color: AppColors.danger),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // Quick Role Selector for Easy Testing
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.slate50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.touch_app_outlined, size: 16, color: AppColors.primary),
                              SizedBox(width: 6),
                              Text(
                                'Pilih Akun Demo (1-Tap):',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.slate700),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _buildDemoRoleChip(
                                roleKey: 'mahasiswa',
                                label: 'Mahasiswa',
                                icon: Icons.person_outline_rounded,
                                email: 'mahasiswa@kampus.ac.id',
                              ),
                              const SizedBox(width: 8),
                              _buildDemoRoleChip(
                                roleKey: 'dosen',
                                label: 'Dosen',
                                icon: Icons.school_outlined,
                                email: 'dosen@kampus.ac.id',
                              ),
                              const SizedBox(width: 8),
                              _buildDemoRoleChip(
                                roleKey: 'admin',
                                label: 'Admin',
                                icon: Icons.admin_panel_settings_outlined,
                                email: 'admin@kampus.ac.id',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    AppTextField(
                      label: 'Email Kampus',
                      hint: 'nama@universitas.ac.id',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20, color: AppColors.slate400),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Email wajib diisi';
                        if (!val.contains('@')) return 'Format email tidak valid';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Kata Sandi',
                      hint: '••••••••',
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: AppColors.slate400),
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 20,
                          color: AppColors.slate400,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Kata sandi wajib diisi';
                        if (val.length < 6) return 'Minimal 6 karakter';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      label: 'Masuk ke Aplikasi',
                      onPressed: _handleLogin,
                      isLoading: authState.isLoading,
                      isFullWidth: true,
                    ),
                    const SizedBox(height: 16),
                    const Row(
                      children: [
                        Expanded(child: Divider(color: AppColors.border)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'atau',
                            style: TextStyle(fontSize: 12, color: AppColors.slate400),
                          ),
                        ),
                        Expanded(child: Divider(color: AppColors.border)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: authState.isLoading ? null : _handleGoogleLogin,
                      icon: Image.asset(
                        'assets/images/google_logo.png',
                        width: 20,
                        height: 20,
                        filterQuality: FilterQuality.high,
                      ),
                      label: const Text(
                        'Masuk / Daftar dengan Google',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.slate800,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                      const Center(
                        child: Text(
                          'Akses multi-role (Mahasiswa, Dosen, Admin) diverifikasi otomatis oleh sistem.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.slate400,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildDemoRoleChip({
    required String roleKey,
    required String label,
    required IconData icon,
    required String email,
  }) {
    final isSelected = _selectedDemoRole == roleKey;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          _emailController.text = email;
          _passwordController.text = 'password123';
          setState(() => _selectedDemoRole = roleKey);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryLight : AppColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? AppColors.primary : AppColors.slate600,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? AppColors.primary : AppColors.slate800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
