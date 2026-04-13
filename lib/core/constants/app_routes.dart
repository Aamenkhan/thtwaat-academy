class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String adminDashboard = '/admin-dashboard';
  static const String teacherDashboard = '/teacher-dashboard';
  static const String studentDashboard = '/student-dashboard';
  static const String courses = '/courses';
  static const String courseDetail = '/course-detail/:id';
  static const String lesson = '/lesson/:id';
  static const String quiz = '/quiz/:id';
  static const String payment = '/payment/:courseId';
  static const String certificate = '/certificate/:id';
  static const String liveClasses = '/live-classes';

  static String courseDetailPath(String id) => '/course-detail/$id';
  static String lessonPath(String id) => '/lesson/$id';
  static String quizPath(String id) => '/quiz/$id';
  static String paymentPath(String courseId) => '/payment/$courseId';
  static String certificatePath(String id) => '/certificate/$id';
}

