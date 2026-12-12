import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../features/assessment/data/assessment_repository.dart';
import '../features/assessment/view_model/assessment_cubit.dart';
import '../features/auditor/view_model/auditor_cubit.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/view_model/auth_cubit.dart';
import '../features/dashboard/view_model/dashboard_cubit.dart';
import '../features/history/view_model/history_cubit.dart';
import '../features/insights/data/insights_repository.dart';
import '../features/insights/view_model/insights_cubit.dart';
import 'di/service_locator.dart';
import 'router/app_router.dart';

class CardioLensApp extends StatefulWidget {
  const CardioLensApp({
    super.key,
    this.authRepositoryOverride,
    this.assessmentRepositoryOverride,
    this.insightsRepositoryOverride,
  });

  final AuthRepository? authRepositoryOverride;
  final AssessmentRepository? assessmentRepositoryOverride;
  final InsightsRepository? insightsRepositoryOverride;

  @override
  State<CardioLensApp> createState() => _CardioLensAppState();
}

class _CardioLensAppState extends State<CardioLensApp> {
  late final AuthCubit _authCubit;
  late final GoRouter _router;

  AuthRepository get _authRepository =>
      widget.authRepositoryOverride ?? ServiceLocator.instance.authRepository;
  AssessmentRepository get _assessmentRepository =>
      widget.assessmentRepositoryOverride ??
      ServiceLocator.instance.assessmentRepository;
  InsightsRepository get _insightsRepository =>
      widget.insightsRepositoryOverride ??
      ServiceLocator.instance.insightsRepository;

  @override
  void initState() {
    super.initState();
    final sl = ServiceLocator.instance;
    _authCubit = AuthCubit(
      authRepository: _authRepository,
      onSessionCleared: () {
        _assessmentRepository.clearCache();
        _insightsRepository.clearCache();
      },
    );
    sl.authInterceptor.onUnauthorized = _authCubit.handleUnauthorized;
    _router = createAppRouter(authCubit: _authCubit);
    _authCubit.restoreSession();
  }

  @override
  void dispose() {
    ServiceLocator.instance.authInterceptor.onUnauthorized = null;
    _router.dispose();
    _authCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sl = ServiceLocator.instance;

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: _authCubit),
        BlocProvider<DashboardCubit>(
          create: (_) => DashboardCubit(repository: _assessmentRepository),
        ),
        BlocProvider<HistoryCubit>(
          create: (_) => HistoryCubit(repository: _assessmentRepository),
        ),
        BlocProvider<AssessmentCubit>(
          create: (_) => AssessmentCubit(
            repository: _assessmentRepository,
            pdfExportService: sl.pdfExportService,
            permissionService: sl.permissionService,
          ),
        ),
        BlocProvider<InsightsCubit>(
          create: (_) => InsightsCubit(repository: _insightsRepository),
        ),
        BlocProvider<AuditorCubit>(
          create: (_) => AuditorCubit(
            insightsRepository: _insightsRepository,
            pdfExportService: sl.pdfExportService,
            permissionService: sl.permissionService,
          ),
        ),
      ],
      child: MaterialApp.router(
        title: 'CardioLens',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
      ),
    );
  }
}
