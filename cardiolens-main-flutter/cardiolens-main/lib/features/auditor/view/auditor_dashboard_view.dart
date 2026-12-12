import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/risk_badge.dart';
import '../../../core/widgets/user_menu_sheet.dart';
import '../view_model/auditor_cubit.dart';
import '../view_model/auditor_state.dart';

class AuditorDashboardView extends StatefulWidget {
  const AuditorDashboardView({super.key});

  @override
  State<AuditorDashboardView> createState() => _AuditorDashboardViewState();
}

class _AuditorDashboardViewState extends State<AuditorDashboardView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AuditorCubit>().loadAuditorData();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => context
                  .read<AuditorCubit>()
                  .loadAuditorData(forceRefresh: true),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Brand Header + Au Avatar Pill
                  Row(
                    children: [
                      const CardioLensHeartIcon(width: 44),
                      const SizedBox(width: 8),
                      const CardioLensWordmark(fontSize: 20),
                      const Spacer(),
                      Semantics(
                        button: true,
                        label: 'Auditor account menu',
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
                                  'Au',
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
                  const SizedBox(height: 20),

                  // Greeting
                  AnimatedEntrance(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Good Morning',
                            style: AppTextStyles.screenTitle.copyWith(
                              fontSize: 23,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Auditor dashboard',
                          style: AppTextStyles.subtitle.copyWith(fontSize: 17),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Hero Teal Model Insights Card
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 90),
                    child: Container(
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
                            'Model Insights',
                            style: AppTextStyles.sectionTitle.copyWith(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Review metrics, global SHAP, explanation stability '
                            'and bias checks',
                            style: AppTextStyles.bodySecondary.copyWith(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton(
                            onPressed: () => context.push('/auditor/insights'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Open Insights',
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
                  const SizedBox(height: 24),

                  // Latest Evaluation KPI Row
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 160),
                    child: BlocBuilder<AuditorCubit, AuditorState>(
                      builder: (context, state) {
                        final info = state.modelInfo;
                        final recallText = info != null
                            ? info.testMetrics.recall.toStringAsFixed(2)
                            : '--';
                        final stabilityText = info != null
                            ? '${info.explanationStability.stabilityPercent}%'
                            : '--';
                        final biasText = info != null
                            ? info.reviewChecklist.biasByAgeAndSex.displayStatus
                            : '--';
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Latest evaluation',
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 19,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _EvaluationKpiCard(
                                    label: 'Recall',
                                    value: recallText,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _EvaluationKpiCard(
                                    label: 'Stability',
                                    value: stabilityText,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _EvaluationKpiCard(
                                    label: 'Bias Gap',
                                    value: biasText,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Review Checklist Card
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 230),
                    child: BlocBuilder<AuditorCubit, AuditorState>(
                      builder: (context, state) {
                        final checklist = state.modelInfo?.reviewChecklist;
                        final isExported =
                            state.exportStatus == AuditExportStatus.exported;
                        return Container(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Review Checklist',
                                style: AppTextStyles.cardTitle.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _ChecklistRow(
                                label: 'Performance vs baseline',
                                statusText: checklist
                                        ?.performanceVsBaseline.displayStatus ??
                                    'Pending',
                                passed:
                                    checklist?.performanceVsBaseline.isPassed ??
                                        false,
                                onTap: () => context
                                    .push('/auditor/model-comparison'),
                              ),
                              const Divider(height: 1, color: AppColors.border),
                              _ChecklistRow(
                                label: 'Explanation Stability',
                                statusText: checklist
                                        ?.explanationStability.displayStatus ??
                                    'Pending',
                                passed:
                                    checklist?.explanationStability.isPassed ??
                                        false,
                                onTap: () => context.push('/auditor/insights'),
                              ),
                              const Divider(height: 1, color: AppColors.border),
                              _ChecklistRow(
                                label: 'Bias by age and sex',
                                statusText: checklist
                                        ?.biasByAgeAndSex.displayStatus ??
                                    'Pending',
                                passed:
                                    checklist?.biasByAgeAndSex.isPassed ??
                                        false,
                                onTap: () =>
                                    context.push('/auditor/bias-check'),
                              ),
                              const Divider(height: 1, color: AppColors.border),
                              _ChecklistRow(
                                label: 'Audit report',
                                statusText:
                                    isExported ? 'Exported' : 'Not exported',
                                passed: isExported,
                                onTap: () =>
                                    context.push('/auditor/audit-report'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Privacy Notice Footer
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 300),
                    child: Text(
                      'Patient records are not shown for auditors',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EvaluationKpiCard extends StatelessWidget {
  const _EvaluationKpiCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySecondary.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTextStyles.screenTitle.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.label,
    required this.statusText,
    required this.passed,
    required this.onTap,
  });

  final String label;
  final String statusText;
  final bool passed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: AppTextStyles.body),
            ),
            const SizedBox(width: 8),
            StatusPill(text: statusText, passed: passed),
          ],
        ),
      ),
    );
  }
}
