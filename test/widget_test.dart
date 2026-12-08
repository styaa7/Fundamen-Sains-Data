import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skripsiflow/app/theme/app_theme.dart';
import 'package:skripsiflow/core/services/ml_api_service.dart';
import 'package:skripsiflow/core/widgets/ai_consultation_helper_card.dart';
import 'package:skripsiflow/core/widgets/ai_topic_review_card.dart';
import 'package:skripsiflow/core/widgets/app_button.dart';
import 'package:skripsiflow/core/widgets/bento_shell.dart';
import 'package:skripsiflow/core/widgets/double_back_exit_scope.dart';
import 'package:skripsiflow/core/widgets/skripsiflow_logo.dart';
import 'package:skripsiflow/features/analytics/presentation/screens/analytics_dashboard_screen.dart';
import 'package:skripsiflow/features/auth/presentation/screens/login_screen.dart';
import 'package:skripsiflow/features/dashboard/presentation/screens/admin_dashboard_screen.dart';
import 'package:skripsiflow/features/dashboard/presentation/screens/lecturer_dashboard_screen.dart';
import 'package:skripsiflow/features/dashboard/presentation/screens/student_dashboard_screen.dart';
import 'package:skripsiflow/features/progress/presentation/screens/progress_timeline_screen.dart';

void main() {
  testWidgets('LoginScreen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      ),
    );
    expect(find.text('Selamat Datang di SkripsiFlow'), findsOneWidget);
    expect(find.text('Email Kampus'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(SkripsiFlowLogo), findsOneWidget);

    // Desktop Split Bento Showcase view
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pump();

    expect(find.text('ROADMAP SKRIPSI TERPANTAU'), findsNothing);
    expect(find.text('AI Topic & Progress Coach'), findsOneWidget);
    expect(find.text('Bimbingan & Kalender'), findsOneWidget);
    expect(find.byType(SkripsiFlowLogo), findsOneWidget);
  });

  testWidgets('BentoShell renders Desktop Left Sidebar on wide screens',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BentoShell(
            activeRoute: '/student/dashboard',
            title: 'Dashboard Mahasiswa',
            child: Text('Konten Bento Desktop'),
          ),
        ),
      ),
    );

    expect(find.text('SkripsiFlow'), findsOneWidget);
    expect(find.text('AI Analytics'), findsOneWidget);
    expect(find.text('Konten Bento Desktop'), findsOneWidget);
  });

  testWidgets('BentoShell renders Mobile Bottom Nav on narrow screens',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BentoShell(
            activeRoute: '/student/dashboard',
            title: 'Dashboard Mahasiswa',
            child: Text('Konten Bento Mobile'),
          ),
        ),
      ),
    );

    expect(find.text('SkripsiFlow'), findsNothing);
    expect(find.text('Roadmap'), findsOneWidget);
    expect(find.text('Konsultasi'), findsOneWidget);
    expect(find.text('Konten Bento Mobile'), findsOneWidget);
  });

  testWidgets('StudentDashboardScreen renders Desktop Bento Grid without layout errors',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const StudentDashboardScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('ROADMAP SKRIPSI ANDA'), findsOneWidget);
    expect(find.text('AI Progress Analytics'), findsOneWidget);
    expect(find.text('Bimbingan Terdekat'), findsOneWidget);
    expect(find.text('Akses Cepat'), findsOneWidget);
  });

  testWidgets('BentoProgressBar and BentoCountUpText animate to target value',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Column(
            children: [
              BentoProgressBar(value: 0.375),
              BentoCountUpText(value: 37.5, decimals: 1, suffix: '%'),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('37.5%'), findsOneWidget);
  });

  testWidgets('BentoResponsiveGrid uses 2 columns on Desktop and 1 on Mobile',
      (WidgetTester tester) async {
    Widget buildGrid() => MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: BentoResponsiveGrid(
                children: [
                  Text('Card A'),
                  Text('Card B'),
                ],
              ),
            ),
          ),
        );

    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildGrid());
    await tester.pump();
    final desktopA = tester.getTopLeft(find.text('Card A'));
    final desktopB = tester.getTopLeft(find.text('Card B'));
    expect(desktopA.dy, desktopB.dy);
    expect(desktopB.dx, greaterThan(desktopA.dx));

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(buildGrid());
    await tester.pump();
    final mobileA = tester.getTopLeft(find.text('Card A'));
    final mobileB = tester.getTopLeft(find.text('Card B'));
    expect(mobileB.dy, greaterThan(mobileA.dy));
  });

  testWidgets('LecturerDashboardScreen renders Desktop & Mobile without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LecturerDashboardScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Persetujuan Roadmap Mahasiswa'), findsOneWidget);
    expect(find.text('Konsultasi Bimbingan'), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Persetujuan Roadmap Mahasiswa'), findsOneWidget);
  });

  testWidgets('AdminDashboardScreen renders Desktop & Mobile without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminDashboardScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Statistik Sistem Skripsi'), findsOneWidget);
    expect(find.text('Manajemen Master Data'), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Statistik Sistem Skripsi'), findsOneWidget);
  });

  testWidgets('ProgressTimelineScreen renders Desktop Bento without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ProgressTimelineScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Roadmap 8 Tahap Skripsi'), findsOneWidget);
    expect(find.text('TOPIK SKRIPSI AKTIF'), findsOneWidget);
  });

  testWidgets('AnalyticsDashboardScreen renders unified Desktop theme',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AnalyticsDashboardScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('AI Progress & ML Analytics'), findsOneWidget);
    expect(find.text('Simulator Parameter Prediksi ML'), findsOneWidget);
  });

  testWidgets('DoubleBackExitScope requires 2 back presses within 2s to exit root',
      (WidgetTester tester) async {
    int systemPopCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') {
        systemPopCalls++;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BentoShell(
            activeRoute: '/student/dashboard',
            title: 'Dashboard',
            child: Text('Konten Dashboard'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(DoubleBackExitScope), findsOneWidget);

    // First back press: blocked, shows prompt SnackBar, does not exit
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(systemPopCalls, 0);
    expect(
      find.text('Tekan kembali sekali lagi untuk keluar aplikasi'),
      findsOneWidget,
    );

    // Wait past 2s exit window -> resets armed state
    await tester.pump(const Duration(seconds: 3));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(systemPopCalls, 0);
    expect(
      find.text('Tekan kembali sekali lagi untuk keluar aplikasi'),
      findsOneWidget,
    );

    // Immediate second back press within 2s -> invokes SystemNavigator.pop
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(systemPopCalls, 1);

    // Non-dashboard pages (Login & non-dashboard tabs) use normal back behavior
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(DoubleBackExitScope), findsNothing);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BentoShell(
            activeRoute: '/student/topic',
            title: 'Topik Skripsi',
            child: Text('Daftar Topik'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(DoubleBackExitScope), findsNothing);
  });

  testWidgets('DoubleBackExitScope allows single back pop on pushed child route',
      (WidgetTester tester) async {
    int systemPopCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') {
        systemPopCalls++;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DoubleBackExitScope(
          child: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DoubleBackExitScope(
                        child: Scaffold(body: Text('Halaman Detail')),
                      ),
                    ),
                  );
                },
                child: const Text('Buka Detail'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Detail'));
    await tester.pumpAndSettle();
    expect(find.text('Halaman Detail'), findsOneWidget);

    // Single back on pushed child pops back immediately without exiting
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Halaman Detail'), findsNothing);
    expect(find.text('Buka Detail'), findsOneWidget);
    expect(systemPopCalls, 0);
  });

  testWidgets('BentoShell bottom nav tabs return to dashboard on back press',
      (WidgetTester tester) async {
    int systemPopCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') {
        systemPopCalls++;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/student/dashboard',
      routes: [
        GoRoute(
          path: '/student/dashboard',
          builder: (_, __) => const BentoShell(
            activeRoute: '/student/dashboard',
            title: 'Dashboard Utama',
            child: Text('Konten Dashboard'),
          ),
        ),
        GoRoute(
          path: '/student/topic',
          builder: (_, __) => const BentoShell(
            activeRoute: '/student/topic',
            title: 'Topik Skripsi',
            child: Text('Konten Topik'),
          ),
        ),
        GoRoute(
          path: '/student/consultation',
          builder: (_, __) => const BentoShell(
            activeRoute: '/student/consultation',
            title: 'Jadwal Bimbingan',
            child: Text('Konten Konsultasi'),
          ),
        ),
        GoRoute(
          path: '/student/progress',
          builder: (_, __) => const BentoShell(
            activeRoute: '/student/progress',
            title: 'Roadmap 8 Tahap',
            child: Text('Konten Roadmap'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Konten Dashboard'), findsOneWidget);

    for (final entry in <String, String>{
      'Topik': 'Konten Topik',
      'Konsultasi': 'Konten Konsultasi',
      'Roadmap': 'Konten Roadmap',
    }.entries) {
      await tester.tap(find.text(entry.key).last);
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Konten Dashboard'), findsOneWidget);
    }

    expect(systemPopCalls, 0);
  });

  testWidgets('SkripsiFlowLogo renders in solid and light variants and across screens',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Row(
            children: [
              SkripsiFlowLogo(size: 48),
              SkripsiFlowLogo(
                size: 48,
                variant: SkripsiFlowLogoVariant.light,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(SkripsiFlowLogo), findsNWidgets(2));

    // Verified on LoginScreen
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      ),
    );
    expect(find.byType(SkripsiFlowLogo), findsOneWidget);

    // Verified on BentoShell Desktop & Mobile
    tester.view.physicalSize = const Size(1280, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const BentoShell(
            activeRoute: '/student/dashboard',
            title: 'Beranda',
            child: Text('Konten'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(SkripsiFlowLogo), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    expect(find.byType(SkripsiFlowLogo), findsOneWidget);
  });

  testWidgets('AppButton shows visible Memproses indicator while loading',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: AppButton(
            label: 'Masuk ke Aplikasi',
            onPressed: null,
            isLoading: true,
            isFullWidth: true,
          ),
        ),
      ),
    );
    expect(find.text('Memproses...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('AiTopicReviewCard renders Gemini feedback and applies suggested title',
      (WidgetTester tester) async {
    String? appliedTitle;
    final review = AiTopicReview.fromJson({
      'ringkasan': 'Topik sudah relevan namun ruang lingkup dataset perlu diperjelas.',
      'kelebihan': ['Objek penelitian spesifik'],
      'saran_perbaikan': ['Tambahkan metrik evaluasi F1-Score'],
      'alternatif_judul': ['Klasifikasi Sentimen Berbasis IndoBERT pada Ulasan Kampus'],
      'model': 'gemini-2.5-flash',
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AiTopicReviewCard(
              review: review,
              onApplyTitle: (val) => appliedTitle = val,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Ulasan & Saran AI'), findsOneWidget);
    expect(find.text('gemini-2.5-flash'), findsOneWidget);
    expect(find.text('Objek penelitian spesifik'), findsOneWidget);
    expect(find.text('Tambahkan metrik evaluasi F1-Score'), findsOneWidget);

    await tester.tap(find.text('Pakai'));
    await tester.pump();
    expect(
      appliedTitle,
      'Klasifikasi Sentimen Berbasis IndoBERT pada Ulasan Kampus',
    );
  });

  testWidgets('AiConsultationHelperCard, AiStudyPlan, and AiSmartTip parse and render cleanly',
      (WidgetTester tester) async {
    final plan = AiStudyPlan.fromJson({
      'fokus_utama': 'Selesaikan validasi dataset minggu ini.',
      'langkah_minggu_ini': ['Bersihkan data duplikat', 'Latih model baseline'],
      'siapkan_untuk_bimbingan': 'Bawa tabel evaluasi akurasi awal.',
      'model': 'gemini-2.5-flash',
    });
    expect(plan.weeklySteps.length, 2);

    final tip = AiSmartTip.fromJson({
      'tip': 'Dokumentasikan metrik evaluasi setiap eksperimen sebelum bimbingan.',
      'kategori': 'Riset',
      'model': 'gemini-2.5-flash',
    });
    expect(tip.category, 'Riset');

    final helper = AiConsultationHelper.fromJson({
      'mode': 'lecturer_summary',
      'ringkasan': 'Mahasiswa siap melanjutkan analisis data.',
      'poin_utama': ['Dataset 1200 baris tervalidasi', 'Baseline akurasi 84%'],
      'rekomendasi': 'Cek pembagian data latih dan uji.',
      'model': 'gemini-2.5-flash',
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: AiConsultationHelperCard(
            helper: helper,
            title: 'Ringkasan Kesiapan Mahasiswa (AI)',
            keyPointsLabel: 'Catatan & Verifikasi Penting:',
            recommendationPrefix: 'Rekomendasi sebelum ACC',
          ),
        ),
      ),
    );

    expect(find.text('Ringkasan Kesiapan Mahasiswa (AI)'), findsOneWidget);
    expect(find.text('Dataset 1200 baris tervalidasi'), findsOneWidget);
    expect(
      find.text('Rekomendasi sebelum ACC: Cek pembagian data latih dan uji.'),
      findsOneWidget,
    );
  });
}
