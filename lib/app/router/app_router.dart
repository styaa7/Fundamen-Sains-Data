import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/topic_model.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/google_registration_screen.dart';
import '../../features/dashboard/presentation/screens/student_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/lecturer_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/lecturer_students_screen.dart';
import '../../features/dashboard/presentation/screens/lecturer_student_detail_screen.dart';
import '../../features/dashboard/presentation/screens/admin_dashboard_screen.dart';
import '../../features/topic/presentation/screens/topic_form_screen.dart';
import '../../features/topic/presentation/screens/topic_detail_screen.dart';
import '../../features/topic/presentation/screens/topic_list_screen.dart';
import '../../features/consultation/presentation/screens/consultation_booking_screen.dart';
import '../../features/consultation/presentation/screens/consultation_list_screen.dart';
import '../../features/progress/presentation/screens/progress_timeline_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/notifications/presentation/screens/notification_center_screen.dart';
import '../../features/admin/presentation/screens/admin_users_screen.dart';
import '../../features/admin/presentation/screens/admin_topics_screen.dart';
import '../../features/admin/presentation/screens/admin_theses_overview_screen.dart';
import '../../features/analytics/presentation/screens/analytics_dashboard_screen.dart';

Page<void> _fadeTabPage(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 160),
      reverseTransitionDuration: const Duration(milliseconds: 140),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: child,
        );
      },
    );

Page<void> _slideUpDetailPage(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  errorBuilder: (context, state) => const SplashScreen(),
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register/google',
      builder: (context, state) => const GoogleRegistrationScreen(),
    ),

    // STUDENT ROUTES
    GoRoute(
      path: '/student/dashboard',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const StudentDashboardScreen()),
    ),
    GoRoute(
      path: '/student/topic',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const TopicListScreen()),
    ),
    GoRoute(
      path: '/student/topic/new',
      pageBuilder: (context, state) => _slideUpDetailPage(
        state,
        TopicFormScreen(
          topicId: state.uri.queryParameters['id'],
          initialTopic: state.extra is TopicSubmission ? state.extra as TopicSubmission : null,
        ),
      ),
    ),
    GoRoute(
      path: '/student/topic/edit/:id',
      pageBuilder: (context, state) => _slideUpDetailPage(
        state,
        TopicFormScreen(
          topicId: state.pathParameters['id'],
          initialTopic: state.extra is TopicSubmission ? state.extra as TopicSubmission : null,
        ),
      ),
    ),
    GoRoute(
      path: '/student/topic/detail/:id',
      pageBuilder: (context, state) => _slideUpDetailPage(
        state,
        TopicDetailScreen(topicId: state.pathParameters['id'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/student/consultation',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const ConsultationListScreen()),
    ),
    GoRoute(
      path: '/student/consultation/book',
      pageBuilder: (context, state) =>
          _slideUpDetailPage(state, const ConsultationBookingScreen()),
    ),
    GoRoute(
      path: '/student/progress',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const ProgressTimelineScreen()),
    ),
    GoRoute(
      path: '/student/profile',
      pageBuilder: (context, state) =>
          _slideUpDetailPage(state, const ProfileScreen()),
    ),
    GoRoute(
      path: '/student/notifications',
      pageBuilder: (context, state) =>
          _slideUpDetailPage(state, const NotificationCenterScreen()),
    ),

    // LECTURER ROUTES
    GoRoute(
      path: '/lecturer/dashboard',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const LecturerDashboardScreen()),
    ),
    GoRoute(
      path: '/lecturer/submissions',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const TopicListScreen()),
    ),
    GoRoute(
      path: '/lecturer/consultations',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const ConsultationListScreen()),
    ),
    GoRoute(
      path: '/lecturer/students',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const LecturerStudentsScreen()),
    ),
    GoRoute(
      path: '/lecturer/students/detail',
      pageBuilder: (context, state) {
        final thesis = state.extra as Map<String, dynamic>;
        return _slideUpDetailPage(
          state,
          LecturerStudentDetailScreen(thesis: thesis),
        );
      },
    ),
    GoRoute(
      path: '/lecturer/profile',
      pageBuilder: (context, state) =>
          _slideUpDetailPage(state, const ProfileScreen()),
    ),
    GoRoute(
      path: '/lecturer/notifications',
      pageBuilder: (context, state) =>
          _slideUpDetailPage(state, const NotificationCenterScreen()),
    ),

    // ANALYTICS ROUTE (accessible from all roles)
    GoRoute(
      path: '/analytics',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const AnalyticsDashboardScreen()),
    ),

    // ADMIN ROUTES
    GoRoute(
      path: '/admin/dashboard',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const AdminDashboardScreen()),
    ),
    GoRoute(
      path: '/admin/users',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const AdminUsersScreen()),
    ),
    GoRoute(
      path: '/admin/topics',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const AdminTopicsScreen()),
    ),
    GoRoute(
      path: '/admin/theses',
      pageBuilder: (context, state) =>
          _fadeTabPage(state, const AdminThesesOverviewScreen()),
    ),
  ],
);
