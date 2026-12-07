import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/user_role.dart';
import '../../../../core/widgets/skripsiflow_logo.dart';
import '../controllers/auth_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), _tryNavigate);
  }

  void _tryNavigate() {
    if (!mounted || _hasNavigated) return;
    final auth = ref.read(authControllerProvider);
    if (auth.isLoading) return;

    _hasNavigated = true;
    if (auth.isAuthenticated) {
      switch (auth.role) {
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
    } else if (auth.needsRegistration) {
      context.go('/register/google');
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authControllerProvider, (_, next) {
      if (!next.isLoading && !(_timer?.isActive ?? false)) {
        _tryNavigate();
      }
    });

    return const Scaffold(
      backgroundColor: AppColors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SkripsiFlowLogo(size: 88, borderRadius: 24),
            SizedBox(height: 24),
            Text(
              'SkripsiFlow',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.slate900,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'SaaS Bimbingan Skripsi Terstruktur',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.slate500,
              ),
            ),
            SizedBox(height: 36),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
