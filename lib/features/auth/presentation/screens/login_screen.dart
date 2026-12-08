import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/user_role.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_svg_icon.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/bento_shell.dart';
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
    final isDesktop = BentoResponsive.isDesktop(context);

    final loginCard = AppCard(
      padding: const EdgeInsets.all(24),
      borderRadius: 20,
      border: Border.all(color: AppColors.slate300),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isDesktop) ...[
              // Brand Header Lockup (Mobile)
              Row(
                children: [
                  const SkripsiFlowLogo(size: 44, borderRadius: 12),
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
              const SizedBox(height: 18),
            ],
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
                                svgIcon: AppIcons.user,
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
    );

    return Scaffold(
      backgroundColor: const Color(0xFFEAEFF0),
      body: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _EditorialDotGridPainter(),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 32.0 : 18.0,
                  vertical: isDesktop ? 32.0 : 22.0,
                ),
                child: isDesktop
                    ? ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1080),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 7,
                              child: _buildDesktopShowcasePanel(),
                            ),
                            const SizedBox(width: 40),
                            SizedBox(
                              width: 430,
                              child: loginCard,
                            ),
                          ],
                        ),
                      )
                    : ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: [
                                _buildHighlightPill(
                                  label: 'Roadmap 8 Tahap',
                                  color: AppColors.primary,
                                  icon: Icons.route_outlined,
                                  svgIcon: AppIcons.route,
                                ),
                                _buildHighlightPill(
                                  label: 'AI Coach & Analytics',
                                  color: AppColors.accent,
                                  icon: Icons.auto_awesome_rounded,
                                  svgIcon: AppIcons.stars,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            loginCard,
                            const SizedBox(height: 14),
                            const Text(
                              'Terintegrasi Kalender & Asisten AI Skripsi',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.slate500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightPill({
    required String label,
    required Color color,
    required IconData icon,
    String? svgIcon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.slate300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (svgIcon != null)
            AppSvgIcon(svgIcon, size: 14, color: color)
          else
            Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopShowcasePanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.slate300),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SkripsiFlowLogo(size: 38, borderRadius: 11),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SkripsiFlow',
                    style: AppTheme.displayFont(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate900,
                    ),
                  ),
                  const Text(
                    'Portal Bimbingan Skripsi Terstruktur',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.slate500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        RichText(
          text: TextSpan(
            style: AppTheme.displayFont(
              fontSize: 31,
              fontWeight: FontWeight.w700,
              color: AppColors.slate900,
              letterSpacing: -0.7,
            ).copyWith(height: 1.22),
            children: const [
              TextSpan(text: 'Kelola bimbingan skripsi lebih terarah dengan '),
              TextSpan(
                text: 'Roadmap 8 Tahap',
                style: TextStyle(color: AppColors.primary),
              ),
              TextSpan(text: ' & '),
              TextSpan(
                text: 'AI Analytics.',
                style: TextStyle(color: AppColors.accent),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Satu ruang kerja editorial untuk mahasiswa, dosen pembimbing, dan admin akademik—dari pra-evaluasi judul hingga persiapan sidang akhir.',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.slate600,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AppCard(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 16,
                  border: Border.all(color: AppColors.slate300),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accentLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const AppSvgIcon(
                          AppIcons.stars,
                          size: 20,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'AI Topic & Progress Coach',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Estimasi kelulusan ML, pra-evaluasi judul, dan target mingguan otomatis.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.slate600,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppCard(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 16,
                  border: Border.all(color: AppColors.slate300),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const AppSvgIcon(
                          AppIcons.calendarCheck,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Bimbingan & Kalender',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Jadwalkan sesi bimbingan, susun agenda AI, dan sinkron ke kalender HP.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.slate600,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDemoRoleChip({
    required String roleKey,
    required String label,
    required IconData icon,
    String? svgIcon,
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
              if (svgIcon != null)
                AppSvgIcon(
                  svgIcon,
                  size: 14,
                  color: isSelected ? AppColors.primary : AppColors.slate600,
                )
              else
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

class _EditorialDotGridPainter extends CustomPainter {
  const _EditorialDotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Light Sage-Zinc canvas so crisp white cards stand out clearly.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFEAEFF0),
    );

    final shortest = size.shortestSide;

    // 1. Richer mesh glow accents (Teal top-left, Indigo bottom-right, soft Amber top-right).
    final tealRadius = (shortest * 0.62).clamp(240.0, 560.0);
    final tealCenter = Offset(size.width * 0.14, size.height * 0.14);
    canvas.drawCircle(
      tealCenter,
      tealRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.19),
            AppColors.primary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: tealCenter, radius: tealRadius)),
    );

    final indigoRadius = (shortest * 0.62).clamp(240.0, 560.0);
    final indigoCenter = Offset(size.width * 0.88, size.height * 0.86);
    canvas.drawCircle(
      indigoCenter,
      indigoRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.accent.withValues(alpha: 0.15),
            AppColors.accent.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: indigoCenter, radius: indigoRadius),
        ),
    );

    final amberRadius = (shortest * 0.44).clamp(160.0, 380.0);
    final amberCenter = Offset(size.width * 0.84, size.height * 0.12);
    const amberAccent = Color(0xFFF59E0B);
    canvas.drawCircle(
      amberCenter,
      amberRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            amberAccent.withValues(alpha: 0.07),
            amberAccent.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: amberCenter, radius: amberRadius),
        ),
    );

    // 2. Fine architectural dot-grid on Sage-Zinc surface.
    final dotPaint = Paint()
      ..color = AppColors.slate500.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;

    const spacing = 22.0;
    for (double y = 11.0; y < size.height; y += spacing) {
      for (double x = 11.0; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), 1.2, dotPaint);
      }
    }

    // 3. Subtle architectural contour rings (top-left) & AI 4-point spark watermark (top-right).
    final contourCenter = Offset(size.width * 0.06, size.height * 0.12);
    canvas.drawCircle(
      contourCenter,
      (shortest * 0.24).clamp(90.0, 190.0),
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.09)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      contourCenter,
      (shortest * 0.32).clamp(130.0, 260.0),
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.05)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    _drawFourPointSpark(
      canvas,
      center: Offset(size.width * 0.91, size.height * 0.14),
      radius: 16,
      color: AppColors.accent.withValues(alpha: 0.11),
    );
    _drawFourPointSpark(
      canvas,
      center: Offset(size.width * 0.885, size.height * 0.195),
      radius: 7,
      color: AppColors.primary.withValues(alpha: 0.12),
    );

    // 4. Sweeping academic roadmap ribbon curves (Teal solid + Indigo dashed parallel).
    final tealWave = Path()
      ..moveTo(-size.width * 0.04, size.height * 0.78)
      ..cubicTo(
        size.width * 0.24,
        size.height * 0.62,
        size.width * 0.56,
        size.height * 0.94,
        size.width * 1.04,
        size.height * 0.68,
      );
    canvas.drawPath(
      tealWave,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    final indigoWave = Path()
      ..moveTo(-size.width * 0.04, size.height * 0.84)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.69,
        size.width * 0.58,
        size.height * 0.99,
        size.width * 1.04,
        size.height * 0.75,
      );
    _drawDashedPath(
      canvas,
      indigoWave,
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
      dashWidth: 10,
      dashSpace: 8,
    );
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dashWidth,
    required double dashSpace,
  }) {
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  void _drawFourPointSpark(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final inner = radius * 0.28;
    final spark = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + inner * 0.4,
        center.dy - inner * 0.4,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + inner * 0.4,
        center.dy + inner * 0.4,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.4,
        center.dy + inner * 0.4,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - inner * 0.4,
        center.dy - inner * 0.4,
        center.dx,
        center.dy - radius,
      )
      ..close();

    canvas.drawPath(spark, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
