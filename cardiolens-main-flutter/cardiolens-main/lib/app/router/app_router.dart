import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/assessment/data/models/assessment_result.dart';
import '../../features/assessment/view/assessment_error_view.dart';
import '../../features/assessment/view/assessment_form_view.dart';
import '../../features/assessment/view/assessment_loading_view.dart';
import '../../features/assessment/view/assessment_result_view.dart';
import '../../features/assessment/view/stability_detail_view.dart';
import '../../features/auditor/view/audit_report_view.dart';
import '../../features/auditor/view/auditor_dashboard_view.dart';
import '../../features/auditor/view/bias_check_view.dart';
import '../../features/auditor/view/model_comparison_view.dart';
import '../../features/auth/view/login_view.dart';
import '../../features/auth/view/onboarding_view.dart';
import '../../features/auth/view_model/auth_cubit.dart';
import '../../features/auth/view_model/auth_state.dart';
import '../../features/dashboard/view/clinician_dashboard_view.dart';
import '../../features/dashboard/view/clinician_shell_view.dart';
import '../../features/history/view/case_detail_view.dart';
import '../../features/history/view/history_view.dart';
import '../../features/insights/view/model_insights_view.dart';

/// Adapts a [Stream] into a [ChangeNotifier] so [GoRouter] re-evaluates
/// authentication and role redirects whenever [AuthCubit] emits a new state.
class _GoRouterRefreshStream extends ChangeNotifier {
  _GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

CustomTransitionPage<T> _fadeSlidePage<T>({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.04, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

GoRouter createAppRouter({required AuthCubit authCubit}) {
  final refreshListenable = _GoRouterRefreshStream(authCubit.stream);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = authCubit.state;
      final location = state.matchedLocation;
      final isPublicRoute = location == '/' || location == '/login';

      if (authState.isCheckingSession) {
        return null;
      }

      if (!authState.isAuthenticated) {
        return isPublicRoute ? null : '/login';
      }

      final homeRoute = authState.role == UserRole.auditor
          ? '/auditor'
          : '/clinician/home';

      // Authenticated user on onboarding or login -> jump to their dashboard.
      if (isPublicRoute) {
        return homeRoute;
      }

      // Enforce strict role separation (Constitution Article 2).
      if (authState.role == UserRole.auditor) {
        final isDoctorOnly = location.startsWith('/clinician') ||
            location.startsWith('/assessment') ||
            location == '/case-detail';
        if (isDoctorOnly) return '/auditor';
      } else {
        // Clinicians can view shared `/auditor/model-comparison` & `/auditor/insights`
        // (both backed by shared endpoints), but never auditor-only dashboards/reports.
        final isAuditorOnly = location == '/auditor' ||
            location == '/auditor/bias-check' ||
            location == '/auditor/audit-report';
        if (isAuditorOnly) return '/clinician/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const OnboardingView(),
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const LoginView(),
        ),
      ),

      // Clinician persistent bottom navigation shell (Home, History, Insights)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ClinicianShellView(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/clinician/home',
                builder: (context, state) => const ClinicianDashboardView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/clinician/history',
                builder: (context, state) => const HistoryView(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/clinician/insights',
                builder: (context, state) =>
                    const ModelInsightsView(isInClinicianShell: true),
              ),
            ],
          ),
        ],
      ),

      // Clinician Assessment Flow
      GoRoute(
        path: '/assessment/form',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const AssessmentFormView(),
        ),
      ),
      GoRoute(
        path: '/assessment/loading',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const AssessmentLoadingView(),
        ),
      ),
      GoRoute(
        path: '/assessment/error',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const AssessmentErrorView(),
        ),
      ),
      GoRoute(
        path: '/assessment/result',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const AssessmentResultView(),
        ),
      ),
      GoRoute(
        path: '/assessment/stability',
        pageBuilder: (context, state) {
          final result = state.extra as AssessmentResult;
          return _fadeSlidePage(
            state: state,
            child: StabilityDetailView(result: result),
          );
        },
      ),
      GoRoute(
        path: '/case-detail',
        pageBuilder: (context, state) {
          final assessment = state.extra as AssessmentResult;
          return _fadeSlidePage(
            state: state,
            child: CaseDetailView(assessment: assessment),
          );
        },
      ),

      // Auditor Flow (patient records never exposed)
      GoRoute(
        path: '/auditor',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const AuditorDashboardView(),
        ),
      ),
      GoRoute(
        path: '/auditor/insights',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const ModelInsightsView(isInClinicianShell: false),
        ),
      ),
      GoRoute(
        path: '/auditor/model-comparison',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const ModelComparisonView(),
        ),
      ),
      GoRoute(
        path: '/auditor/bias-check',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const BiasCheckView(),
        ),
      ),
      GoRoute(
        path: '/auditor/audit-report',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const AuditReportView(),
        ),
      ),
    ],
  );
}
