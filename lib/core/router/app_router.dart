import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/approvals/presentation/screens/approvals_screen.dart';
import '../../features/attendance/presentation/screens/attendance_clock_screen.dart';
import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/company/presentation/screens/company_hub_screen.dart';
import '../../features/company/presentation/screens/directory_screen.dart';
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
  static const String company = '/company';
  static const String directory = '/directory';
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

CustomTransitionPage<T> _fadePage<T>({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(opacity: curved, child: child);
    },
  );
}

CustomTransitionPage<T> _slideFadePage<T>({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.06, 0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(
          opacity: curved,
          child: child,
        ),
      );
    },
  );
}

CustomTransitionPage<T> _modalPopupPage<T>({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 360),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutQuart,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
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
        pageBuilder: (context, state) => _fadePage(
          state: state,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) => _fadePage(
          state: state,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (context, state) => _fadePage(
          state: state,
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.attendanceClock,
        pageBuilder: (context, state) {
          final isClockOut = state.uri.queryParameters['mode'] == 'out';
          return _modalPopupPage(
            state: state,
            child: AttendanceClockScreen(isClockOut: isClockOut),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.leaves,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const LeavesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.leaveNew,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const LeaveFormScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.overtimes,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const OvertimesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.overtimeNew,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const OvertimeFormScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.reimbursements,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const ReimbursementsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.reimbursementNew,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const ReimbursementFormScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.approvals,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const ApprovalsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.payslips,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const PayslipsScreen(),
        ),
      ),
      GoRoute(
        path: '${AppRoutes.payslips}/:publicId',
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: PayslipDetailScreen(
            publicId: state.pathParameters['publicId'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.bupot,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const BupotScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.loans,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const LoansScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.loanNew,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const LoanFormScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const NotificationsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.company,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: CompanyHubScreen(
            initialTab: state.uri.queryParameters['tab'] ?? 'pengumuman',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.directory,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const DirectoryScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.settingsPassword,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const ChangePasswordScreen(),
        ),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
