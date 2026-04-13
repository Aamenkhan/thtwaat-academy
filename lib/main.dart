import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/constants/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'features/admin/screens/admin_dashboard.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/certificate/screens/certificate_screen.dart';
import 'features/courses/screens/course_detail.dart';
import 'features/courses/screens/course_list.dart';
import 'features/courses/screens/lesson_player.dart';
import 'features/live_class/screens/live_class_list.dart';
import 'features/payment/screens/payment_screen.dart';
import 'features/quiz/screens/quiz_screen.dart';
import 'features/student/screens/student_dashboard.dart';
import 'features/teacher/screens/teacher_dashboard.dart';
import 'services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final goRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: GoRouterRefreshStream(
      ref.watch(authServiceProvider).authStateChanges,
    ),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(path: AppRoutes.register, builder: (_, __) => const RegisterScreen()),
      GoRoute(
        path: AppRoutes.adminDashboard,
        builder: (_, __) => const AdminDashboard(),
      ),
      GoRoute(
        path: AppRoutes.teacherDashboard,
        builder: (_, __) => const TeacherDashboard(),
      ),
      GoRoute(
        path: AppRoutes.studentDashboard,
        builder: (_, __) => const StudentDashboard(),
      ),
      GoRoute(path: AppRoutes.courses, builder: (_, __) => const CourseList()),
      GoRoute(
        path: AppRoutes.courseDetail,
        builder: (_, state) =>
            CourseDetail(courseId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.lesson,
        builder: (_, state) =>
            LessonPlayer(lessonId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.quiz,
        builder: (_, state) => QuizScreen(quizId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.payment,
        builder: (_, state) =>
            PaymentScreen(courseId: state.pathParameters['courseId'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.certificate,
        builder: (_, state) =>
            _PlaceholderScreen(title: 'Certificate ${state.pathParameters['id'] ?? ''}'),
      ),
      GoRoute(path: AppRoutes.liveClasses, builder: (_, __) => const LiveClassList()),
    ],
    redirect: (_, state) {
      final isLoading = authState.isLoading;
      final user = authState.valueOrNull;
      final path = state.matchedLocation;

      if (isLoading) return path == AppRoutes.splash ? null : AppRoutes.splash;
      final isAuthPage = path == AppRoutes.login || path == AppRoutes.register;
      final isSplash = path == AppRoutes.splash;

      if (user == null) {
        if (isAuthPage) return null;
        return AppRoutes.login;
      }

      if (isSplash || isAuthPage) return AppRoutes.studentDashboard;
      return null;
    },
  );
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: ThtwaatAcademyApp()));
}

class ThtwaatAcademyApp extends ConsumerWidget {
  const ThtwaatAcademyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    return MaterialApp.router(
      title: 'Thtwaat Academy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}

class _RoleDashboard extends ConsumerWidget {
  final String title;
  const _RoleDashboard({required this.title});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            await ref.read(authServiceProvider).signOut();
            if (context.mounted) context.go(AppRoutes.login);
          },
          child: const Text('Sign Out'),
        ),
      ),
    );
  }
}

class _PlaceholderScreen extends StatelessWidget {
  final String title;
  const _PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text(title)),
    );
  }
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
