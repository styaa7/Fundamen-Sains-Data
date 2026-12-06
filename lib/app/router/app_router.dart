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
      builder: (context, state) => const StudentDashboardScreen(),
    ),
    GoRoute(
      path: '/student/topic',
      builder: (context, state) => const TopicListScreen(),
    ),
    GoRoute(
      path: '/student/topic/new',
      builder: (context, state) => TopicFormScreen(
        topicId: state.uri.queryParameters['id'],
        initialTopic: state.extra is TopicSubmission ? state.extra as TopicSubmission : null,
      ),
    ),
    GoRoute(
      path: '/student/topic/edit/:id',
      builder: (context, state) => TopicFormScreen(
        topicId: state.pathParameters['id'],
        initialTopic: state.extra is TopicSubmission ? state.extra as TopicSubmission : null,
      ),
    ),
    GoRoute(
      path: '/student/topic/detail/:id',
      builder: (context, state) => TopicDetailScreen(topicId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/student/consultation',
      builder: (context, state) => const ConsultationListScreen(),
    ),
    GoRoute(
      path: '/student/consultation/book',
      builder: (context, state) => const ConsultationBookingScreen(),
    ),
    GoRoute(
      path: '/student/progress',
      builder: (context, state) => const ProgressTimelineScreen(),
    ),
    GoRoute(
      path: '/student/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/student/notifications',
      builder: (context, state) => const NotificationCenterScreen(),
    ),

    // LECTURER ROUTES
    GoRoute(
      path: '/lecturer/dashboard',
      builder: (context, state) => const LecturerDashboardScreen(),
    ),
    GoRoute(
      path: '/lecturer/submissions',
      builder: (context, state) => const TopicListScreen(),
    ),
    GoRoute(
      path: '/lecturer/consultations',
      builder: (context, state) => const ConsultationListScreen(),
    ),
    GoRoute(
      path: '/lecturer/students',
      builder: (context, state) => const LecturerStudentsScreen(),
    ),
    GoRoute(
      path: '/lecturer/students/detail',
      builder: (context, state) {
        final thesis = state.extra as Map<String, dynamic>;
        return LecturerStudentDetailScreen(thesis: thesis);
      },
    ),
    GoRoute(
      path: '/lecturer/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/lecturer/notifications',
      builder: (context, state) => const NotificationCenterScreen(),
    ),

    // ANALYTICS ROUTE (accessible from all roles)
    GoRoute(
      path: '/analytics',
      builder: (context, state) => const AnalyticsDashboardScreen(),
    ),

    // ADMIN ROUTES
    GoRoute(
      path: '/admin/dashboard',
      builder: (context, state) => const AdminDashboardScreen(),
    ),
    GoRoute(
      path: '/admin/users',
      builder: (context, state) => const AdminUsersScreen(),
    ),
    GoRoute(
      path: '/admin/topics',
      builder: (context, state) => const AdminTopicsScreen(),
    ),
    GoRoute(
      path: '/admin/theses',
      builder: (context, state) => const AdminThesesOverviewScreen(),
    ),
  ],
);
