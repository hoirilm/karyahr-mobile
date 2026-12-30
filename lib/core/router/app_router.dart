import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/approvals/presentation/screens/approvals_screen.dart';
import '../../features/attendance/presentation/screens/attendance_clock_screen.dart';
import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/leaves/presentation/screens/leave_form_screen.dart';
import '../../features/leaves/presentation/screens/leaves_screen.dart';
import '../../features/loans/presentation/screens/loan_form_screen.dart';
import '../../features/loans/presentation/screens/loans_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/overtimes/presentation/screens/overtime_form_screen.dart';
import '../../features/overtimes/presentation/screens/overtimes_screen.dart';
import '../../features/payslips/presentation/screens/bupot_screen.dart';
import '../../features/payslips/presentation/screens/payslip_detail_screen.dart';
import '../../features/payslips/presentation/screens/payslips_screen.dart';
import '../../features/reimbursements/presentation/screens/reimbursement_form_screen.dart';
import '../../features/reimbursements/presentation/screens/reimbursements_screen.dart';
import '../../features/settings/presentation/screens/change_password_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String home = '/';
  static const String attendanceClock = '/attendance/clock';
  static const String leaves = '/leaves';
  static const String leaveNew = '/leaves/new';
  static const String overtimes = '/overtimes';
  static const String overtimeNew = '/overtimes/new';
  static const String reimbursements = '/reimbursements';
  static const String reimbursementNew = '/reimbursements/new';
  static const String approvals = '/approvals';
  static const String payslips = '/payslips';
  static const String bupot = '/bupot';
  static const String loans = '/loans';
  static const String loanNew = '/loans/new';
  static const String notifications = '/notifications';
  static const String settings = '/settings';
  static const String settingsPassword = '/settings/password';
}

/// Bridge antara Riverpod [authControllerProvider] dan [GoRouter.refreshListenable]
/// agar router tidak dibuat ulang setiap perubahan state.
class _AuthRouterRefreshNotifier extends ChangeNotifier {
  _AuthRouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(
      authControllerProvider,
      (_, _) => notifyListeners(),
    );
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.status == AuthStatus.unknown) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (authState.status == AuthStatus.unauthenticated) {
        return location == AppRoutes.login ? null : AppRoutes.login;
      }

      if (authState.status == AuthStatus.authenticated) {
        if (location == AppRoutes.splash || location == AppRoutes.login) {
          return AppRoutes.home;
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.attendanceClock,
        builder: (context, state) {
          final isClockOut = state.uri.queryParameters['mode'] == 'out';
          return AttendanceClockScreen(isClockOut: isClockOut);
        },
      ),
      GoRoute(
        path: AppRoutes.leaves,
        builder: (context, state) => const LeavesScreen(),
      ),
      GoRoute(
        path: AppRoutes.leaveNew,
        builder: (context, state) => const LeaveFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.overtimes,
        builder: (context, state) => const OvertimesScreen(),
      ),
      GoRoute(
        path: AppRoutes.overtimeNew,
        builder: (context, state) => const OvertimeFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.reimbursements,
        builder: (context, state) => const ReimbursementsScreen(),
      ),
      GoRoute(
        path: AppRoutes.reimbursementNew,
        builder: (context, state) => const ReimbursementFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.approvals,
        builder: (context, state) => const ApprovalsScreen(),
      ),
      GoRoute(
        path: AppRoutes.payslips,
        builder: (context, state) => const PayslipsScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.payslips}/:publicId',
        builder: (context, state) => PayslipDetailScreen(
          publicId: state.pathParameters['publicId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.bupot,
        builder: (context, state) => const BupotScreen(),
      ),
      GoRoute(
        path: AppRoutes.loans,
        builder: (context, state) => const LoansScreen(),
      ),
      GoRoute(
        path: AppRoutes.loanNew,
        builder: (context, state) => const LoanFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settingsPassword,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
