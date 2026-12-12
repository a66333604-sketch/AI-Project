import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/app_back_header.dart';
import '../../auth/view_model/auth_cubit.dart';
import '../../auth/view_model/auth_state.dart';
import '../data/insights_repository.dart';
import '../view_model/insights_cubit.dart';
import '../view_model/insights_state.dart';

class ModelInsightsView extends StatefulWidget {
  const ModelInsightsView({
    super.key,
    this.isInClinicianShell = false,
  });

  final bool isInClinicianShell;

  @override
  State<ModelInsightsView> createState() => _ModelInsightsViewState();
}

class _ModelInsightsViewState extends State<ModelInsightsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<InsightsCubit>().loadModelInfo();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = context.select((AuthCubit c) => c.state.role);

    final content = SafeArea(
      bottom: !widget.isInClinicianShell,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: BlocBuilder<InsightsCubit, InsightsState>(
            builder: (context, state) {
              if (state.isLoading && state.metrics.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              if (state.errorMessage != null && state.metrics.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          state.errorMessage!,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.subtitle,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => context
                              .read<InsightsCubit>()
                              .loadModelInfo(forceRefresh: true),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (state.metrics.length < 4) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => context
                    .read<InsightsCubit>()
                    .loadModelInfo(forceRefresh: true),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppBackHeader(
                        title: 'Model Insights',
                        subtitle:
                            'Best model: ${state.modelName}, compared with ${state.baselineModelName.toLowerCase()}',
                        onBack: () {
                          if (widget.isInClinicianShell) {
                            context.go('/clinician/home');
                          } else if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(
                              role == UserRole.auditor
                                  ? '/auditor'
                                  : '/clinician/home',
                            );
                          }
                        },
                      ),
                    const SizedBox(height: 18),

                    // Performance Section Header + Compare link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Performance',
                          style: AppTextStyles.sectionTitle.copyWith(
                            fontSize: 19,
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              context.push('/auditor/model-comparison'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            minimumSize: const Size(48, 48),
                          ),
                          child: const Text(
                            'Compare 7 models',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // 2x2 Performance Cards matching Figma
                    AnimatedEntrance(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _MetricCard(
                                  data: state.metrics[0],
                                  onTap: () => context
                                      .push('/auditor/model-comparison'),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _MetricCard(
                                  data: state.metrics[1],
                                  onTap: () => context
                                      .push('/auditor/model-comparison'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _MetricCard(
                                  data: state.metrics[2],
                                  onTap: () => context
                                      .push('/auditor/model-comparison'),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _MetricCard(
                                  data: state.metrics[3],
                                  onTap: () => context
                                      .push('/auditor/model-comparison'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Global SHAP Card
                    AnimatedEntrance(
                      delay: const Duration(milliseconds: 110),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Top features (global SHAP)',
                              style: AppTextStyles.sectionTitle.copyWith(
                                fontSize: 17.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            for (int i = 0;
                                i < state.globalShap.length;
                                i++) ...[
                              _GlobalShapBarRow(
                                feature: state.globalShap[i],
                                delayMs: i * 70,
                              ),
                              if (i != state.globalShap.length - 1)
                                const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Stability & Bias Check Cards
                    AnimatedEntrance(
                      delay: const Duration(milliseconds: 190),
                      child: Row(
                        children: [
                          Expanded(
                            child: _HighlightSummaryCard(
                              title: 'Explanation stability',
                              value: '${state.stabilityPercent}%',
                              subtitle: 'Top factors unchanged',
                              onTap: () =>
                                  context.push('/auditor/model-comparison'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _HighlightSummaryCard(
                              title: 'Bias check',
                              value: state.biasSummary,
                              subtitle: 'Recall by sex and age',
                              onTap: () => context.push('/auditor/bias-check'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Export Audit Report CTA
                    AnimatedEntrance(
                      delay: const Duration(milliseconds: 250),
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () =>
                              context.push('/auditor/audit-report'),
                          child: const Text(
                            'Export audit report',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              );
            },
          ),
        ),
      ),
    );

    if (widget.isInClinicianShell) return content;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: content,
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.data,
    required this.onTap,
  });

  final ModelMetricCardData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Material(
        color: data.isPriority ? AppColors.riskLowCardBg : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color:
                data.isPriority ? AppColors.riskLowCardBorder : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySecondary.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  data.value,
                  style: AppTextStyles.heroTitle.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.baselineText,
                  style: AppTextStyles.bodySecondary.copyWith(fontSize: 13.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlobalShapBarRow extends StatelessWidget {
  const _GlobalShapBarRow({
    required this.feature,
    required this.delayMs,
  });

  final GlobalShapFeature feature;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Row(
      children: [
        SizedBox(
          width: 112,
          child: Text(
            feature.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySecondary.copyWith(fontSize: 13),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: reduceMotion ? feature.normalizedWidth : 0.0,
                end: feature.normalizedWidth,
              ),
              duration: Duration(milliseconds: 520 + delayMs),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 12,
                  backgroundColor: AppColors.riskLowSoftBg,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.riskLow),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 34,
          child: Text(
            feature.importance.toStringAsFixed(2),
            textAlign: TextAlign.right,
            style: AppTextStyles.body.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _HighlightSummaryCard extends StatelessWidget {
  const _HighlightSummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String value;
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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.caption.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: AppTextStyles.sectionTitle.copyWith(
                    color: AppColors.riskLow,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
