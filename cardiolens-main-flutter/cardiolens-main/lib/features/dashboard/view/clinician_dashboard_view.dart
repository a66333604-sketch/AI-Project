import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/risk_badge.dart';
import '../../../core/widgets/user_menu_sheet.dart';
import '../../assessment/data/models/assessment_result.dart';
import '../../assessment/view_model/assessment_cubit.dart';
import '../../auth/view_model/auth_cubit.dart';
import '../view_model/dashboard_cubit.dart';
import '../view_model/dashboard_state.dart';

class ClinicianDashboardView extends StatefulWidget {
  const ClinicianDashboardView({super.key});

  @override
  State<ClinicianDashboardView> createState() => _ClinicianDashboardViewState();
}

class _ClinicianDashboardViewState extends State<ClinicianDashboardView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DashboardCubit>().loadRecentCases();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final doctorName = context.select((AuthCubit c) => c.state.displayName);
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => context.read<DashboardCubit>().loadRecentCases(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Brand Header + Dr Avatar Pill
                Row(
                  children: [
                    const CardioLensHeartIcon(width: 44),
                    const SizedBox(width: 8),
                    const CardioLensWordmark(fontSize: 20),
                    const Spacer(),
                    Semantics(
                      button: true,
                      label: 'Doctor account menu',
                      child: InkWell(
                        onTap: () => showUserMenuSheet(context),
                        borderRadius: BorderRadius.circular(24),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: Container(
                              width: 42,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                borderRadius: BorderRadius.circular(100),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Dr',
                                style: AppTextStyles.cardTitle.copyWith(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Greeting
                AnimatedEntrance(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Good Morning, $doctorName',
                          style: AppTextStyles.screenTitle.copyWith(
                            fontSize: 23,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Clinician dashboard',
                        style: AppTextStyles.subtitle.copyWith(fontSize: 17),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Hero Teal New Assessment Card
                AnimatedEntrance(
                  delay: const Duration(milliseconds: 90),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.primary, Color(0xFF0B6770)],
                      ),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.22),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'New Assessment',
                          style: AppTextStyles.sectionTitle.copyWith(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Enter clinical parameters to get a heart disease '
                          'risk prediction with clear explanations',
                          style: AppTextStyles.bodySecondary.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton(
                          onPressed: () {
                            context.read<AssessmentCubit>().startNewForm();
                            context.push('/assessment/form');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Start assessment',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                // Quick Navigation Tiles: History & Model Insights
                AnimatedEntrance(
                  delay: const Duration(milliseconds: 160),
                  child: Row(
                    children: [
                      Expanded(
                        child: _QuickActionCard(
                          icon: Icons.history_rounded,
                          title: 'History',
                          subtitle: 'Past cases and SHAP',
                          onTap: () => context.go('/clinician/history'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _QuickActionCard(
                          icon: Icons.leaderboard_rounded,
                          title: 'Model Insights',
                          subtitle: 'Metrics and features',
                          onTap: () => context.go('/clinician/insights'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Recent Cases Header
                AnimatedEntrance(
                  delay: const Duration(milliseconds: 220),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recent Cases',
                        style: AppTextStyles.fieldLabel.copyWith(fontSize: 13.5),
                      ),
                      TextButton(
                        onPressed: () => context.go('/clinician/history'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: Text(
                          'View all',
                          style: AppTextStyles.fieldLabel.copyWith(
                            fontSize: 13,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),

                // Reactive Recent Cases List
                BlocBuilder<DashboardCubit, DashboardState>(
                  builder: (context, state) {
                    if (state.isLoading && state.recentCases.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      );
                    }
                    if (state.errorMessage != null &&
                        state.recentCases.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              state.errorMessage!,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySecondary,
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => context
                                  .read<DashboardCubit>()
                                  .loadRecentCases(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      );
                    }
                    if (state.recentCases.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          'No saved assessments yet. Start a new assessment above.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySecondary,
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (int i = 0; i < state.recentCases.length; i++) ...[
                          AnimatedEntrance(
                            delay: Duration(milliseconds: 260 + i * 60),
                            child: _RecentCaseTile(
                              assessment: state.recentCases[i],
                              onTap: () {
                                context.push(
                                  '/case-detail',
                                  extra: state.recentCases[i],
                                );
                              },
                            ),
                          ),
                          if (i != state.recentCases.length - 1)
                            const SizedBox(height: 12),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.primary, size: 28),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentCaseTile extends StatelessWidget {
  const _RecentCaseTile({
    required this.assessment,
    required this.onTap,
  });

  final AssessmentResult assessment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assessment.patientId,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w500,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        assessment.timestampLabel,
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ],
                  ),
                ),
                RiskBadge(
                  level: assessment.riskLevel,
                  text: assessment.badgeText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
