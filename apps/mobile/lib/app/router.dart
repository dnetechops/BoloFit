import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/auth/session_controller.dart';
import '../features/dashboard/presentation/today_screen.dart';
import '../features/health_profile/presentation/health_profile_screen.dart';
import '../features/health_profile/presentation/lab_marker_screen.dart';
import '../features/health_profile/presentation/vital_screen.dart';
import '../features/health_profile/domain/report_parser.dart';
import '../features/health_profile/presentation/scan_report.dart';
import '../features/history/presentation/day_screen.dart';
import '../features/history/presentation/week_screen.dart';
import '../features/my_foods/presentation/my_foods_screen.dart';
import '../features/onboarding/presentation/login_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/onboarding/presentation/register_screen.dart';
import '../features/onboarding/presentation/splash_screen.dart';
import '../features/account/presentation/privacy_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/schedule/data/reminder_scheduler.dart';
import '../features/schedule/presentation/schedule_screen.dart';
import '../features/voice_log/presentation/log_screen.dart';
import 'shell.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const onboarding = '/onboarding';
  // Tabs (M31): Home, Nutrition, Health, Profile.
  static const today = '/today';
  static const week = '/today/week';
  static String weekDay(String date) => '/today/week/day/$date';
  static const log = '/log'; // Nutrition tab (reminder taps open it too)
  static const myFoods = '/log/foods';
  static const health = '/health';
  static String vital(String kind) => '/health/vital/$kind';
  static String lab(String marker) => '/health/lab/$marker';
  static const scan = '/health/scan';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const privacy = '/profile/privacy';
  static const schedule = '/profile/reminders';
}

/// Where the session state allows [location] to go. Null = stay.
String? sessionRedirect(SessionState session, String location) {
  const publicRoutes = {Routes.login, Routes.register};
  return switch (session) {
    SessionRestoring() => location == Routes.splash ? null : Routes.splash,
    SignedOut() => publicRoutes.contains(location) ? null : Routes.login,
    SignedIn(needsOnboarding: true) =>
      location == Routes.onboarding ? null : Routes.onboarding,
    SignedIn() =>
      location == Routes.splash ||
              location == Routes.onboarding ||
              publicRoutes.contains(location)
          ? Routes.today
          : null,
  };
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) =>
        sessionRedirect(ref.read(sessionProvider), state.matchedLocation),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: Routes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.today,
                builder: (_, _) => const TodayScreen(),
                routes: [
                  GoRoute(
                    path: 'week',
                    builder: (_, _) => const WeekScreen(),
                    routes: [
                      GoRoute(
                        path: 'day/:date',
                        builder: (_, state) =>
                            DayScreen(date: state.pathParameters['date']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.log,
                builder: (_, _) => const LogScreen(),
                routes: [
                  GoRoute(
                    path: 'foods',
                    builder: (_, _) => const MyFoodsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.health,
                builder: (_, _) => const HealthProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'vital/:kind',
                    builder: (_, state) =>
                        VitalScreen(kind: state.pathParameters['kind']!),
                  ),
                  GoRoute(
                    path: 'lab/:marker',
                    builder: (_, state) => LabMarkerScreen(
                      marker: state.pathParameters['marker']!,
                    ),
                  ),
                  GoRoute(
                    path: 'scan',
                    builder: (_, state) => ScanReviewScreen(
                      // No scan (e.g. restored after the app was killed):
                      // the empty screen offers to add by hand.
                      scan:
                          state.extra as ReportScan? ??
                          const ReportScan(values: []),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) => const EditProfileScreen(),
                  ),
                  GoRoute(
                    path: 'privacy',
                    builder: (_, _) => const PrivacyScreen(),
                  ),
                  GoRoute(
                    path: 'reminders',
                    builder: (_, _) => const ScheduleScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  // A tapped reminder opens its route (the redirect still guards sign-in).
  final taps = ref.read(reminderSchedulerProvider).taps.listen(router.go);
  ref.onDispose(taps.cancel);
  ref.onDispose(router.dispose);
  return router;
});
