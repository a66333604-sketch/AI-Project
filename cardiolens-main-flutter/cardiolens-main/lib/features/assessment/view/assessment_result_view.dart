import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/app_back_header.dart';
import '../../../core/widgets/risk_badge.dart';
import '../data/models/assessment_result.dart';
import '../data/models/shap_factor.dart';
import '../view_model/assessment_cubit.dart';
import '../view_model/assessment_state.dart';

class AssessmentResultView extends StatelessWidget {
  const AssessmentResultView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocConsumer<AssessmentCubit, AssessmentState>(
          listenWhen: (p, c) =>
              p.exportPhase != c.exportPhase &&
              c.exportPhase == ExportPhase.failed,
          listener: (context, state) {
            if (state.exportErrorMessage == null) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.exportErrorMessage!),
                action: state.isPermissionPermanent
                    ? SnackBarAction(
                        label: 'Settings',
                        textColor: AppColors.primaryLight,
                        onPressed: () => context
                            .read<AssessmentCubit>()
                            .openPermissionSettings(),
                      )
                    : null,
              ),
            );
          },
          builder: (context, state) {
            final result = state.result;
            if (result == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('No assessment result loaded.'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => context.go('/clinician/home'),
                      child: const Text('Dashboard'),
                    ),
                  ],
                ),
              );
            }

            final probColor = switch (result.riskLevel) {
              RiskLevel.high => AppColors.riskHigh,
              RiskLevel.moderate => AppColors.riskModerateText,
              RiskLevel.low => AppColors.riskLow,
            };

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppBackHeader(
                              title: 'Assessment Result',
                              onBack: () => context.pop(),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Text(
                                '${result.patientId}      ${result.timestampLabel}',
                                style: AppTextStyles.bodySecondary.copyWith(
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // 1. Risk Assessment Summary Card + Animated Meter
                            AnimatedEntrance(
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
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Risk assessment',
                                                style: AppTextStyles
                                                    .bodySecondary,
                                              ),
                                              const SizedBox(height: 8),
                                              RiskBadge(
                                                level: result.riskLevel,
                                                text: result.riskLevel.fullLabel,
                                                large: true,
                                              ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            TweenAnimationBuilder<double>(
                                              tween: Tween<double>(
                                                begin: 0,
                                                end: result.probabilityPercent
                                                    .toDouble(),
                                              ),
                                              duration: const Duration(
                                                milliseconds: 650,
                                              ),
                                              curve: Curves.easeOutCubic,
                                              builder: (context, val, _) {
                                                return Text(
                                                  '${val.round()}%',
                                                  style: AppTextStyles
                                                      .heroTitle
                                                      .copyWith(
                                                    fontSize: 30,
                                                    color: probColor,
                                                    height: 1.1,
                                                  ),
                                                );
                                              },
                                            ),
                                            Text(
                                              'probability',
                                              style: AppTextStyles.caption
                                                  .copyWith(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w300,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 18),
                                    _AnimatedRiskMeter(
                                      probability: result.probability,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // 2. SHAP Explanation Card
                            AnimatedEntrance(
                              delay: const Duration(milliseconds: 100),
                              child: _ShapExplanationCard(
                                factors: result.shapFactors,
                              ),
                            ),
                            const SizedBox(height: 18),

                            // 3. Stability Verification Card (tappable -> Stability Detail)
                            AnimatedEntrance(
                              delay: const Duration(milliseconds: 190),
                              child: MergeSemantics(
                                child: Material(
                                  color: AppColors.surface,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  child: InkWell(
                                    onTap: () => context.push(
                                      '/assessment/stability',
                                      extra: result,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            color: AppColors.riskLow,
                                            size: 28,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Stable explanation',
                                                  style:
                                                      AppTextStyles.cardTitle
                                                          .copyWith(
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Top factors stay the same at '
                                                  '${result.stabilityPercent}% of perturbation tests',
                                                  style: AppTextStyles.caption,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            color: AppColors.textSecondary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Exported Floating Navy Toast (Exact Figma Exporting State)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      child: state.exportPhase == ExportPhase.exported &&
                              state.exportedFile != null
                          ? Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                              child: Semantics(
                                liveRegion: true,
                                container: true,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.toastBackground,
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.16,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.primaryLight,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Report Saved',
                                              style: AppTextStyles.bodySecondary
                                                  .copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            Text(
                                              state.exportedFile!.fileName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyles.caption
                                                  .copyWith(
                                                color: Colors.white
                                                    .withValues(alpha: 0.85),
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => context
                                            .read<AssessmentCubit>()
                                            .shareExportedReport(),
                                        style: TextButton.styleFrom(
                                          foregroundColor:
                                              AppColors.primaryLight,
                                          minimumSize: const Size(56, 48),
                                        ),
                                        child: const Text(
                                          'Share',
                                          style: TextStyle(
                                            fontFamily:
                                                AppTextStyles.fontFamily,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    // Bottom Action Bar: Dashboard + Export Report / Preparing
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: OutlinedButton(
                                onPressed: () => context.go('/clinician/home'),
                                child: const Text('Dashboard'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _ExportActionButton(
                              exportPhase: state.exportPhase,
                              onExport: () => context
                                  .read<AssessmentCubit>()
                                  .exportCurrentReportPdf(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AnimatedRiskMeter extends StatelessWidget {
  const _AnimatedRiskMeter({required this.probability});

  final double probability;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return SizedBox(
              height: 22,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 11,
                          decoration: const BoxDecoration(
                            color: AppColors.riskLow,
                            borderRadius: BorderRadius.horizontal(
                              left: Radius.circular(6),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Container(
                          height: 11,
                          color: AppColors.riskModerate,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Container(
                          height: 11,
                          decoration: const BoxDecoration(
                            color: AppColors.riskHigh,
                            borderRadius: BorderRadius.horizontal(
                              right: Radius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: reduceMotion ? probability : 0.0,
                      end: probability,
                    ),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) {
                      final left = (value.clamp(0.03, 0.97) * width) - 9;
                      return Positioned(
                        left: left.clamp(0.0, width - 18),
                        child: child!,
                      );
                    },
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.textPrimary,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Low', style: AppTextStyles.badge),
            Text('Moderate', style: AppTextStyles.badge),
            Text('High', style: AppTextStyles.badge),
          ],
        ),
      ],
    );
  }
}

class _ShapExplanationCard extends StatelessWidget {
  const _ShapExplanationCard({required this.factors});

  final List<ShapFactor> factors;

  @override
  Widget build(BuildContext context) {
    final maxAbs = factors.fold<double>(
      0.30,
      (prev, f) => f.impact.abs() > prev ? f.impact.abs() : prev,
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Why this result',
                style: AppTextStyles.fieldLabel.copyWith(fontSize: 15),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendDot(
                    color: AppColors.riskHigh,
                    label: 'Raises risk',
                  ),
                  const SizedBox(width: 12),
                  _LegendDot(
                    color: AppColors.shapLowersRisk,
                    label: 'Lowers risk',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          for (int i = 0; i < factors.length; i++) ...[
            _ShapBarRow(
              factor: factors[i],
              maxAbsImpact: maxAbs,
              delayMs: 80 * i,
            ),
            if (i != factors.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontSize: 10.5,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ShapBarRow extends StatelessWidget {
  const _ShapBarRow({
    required this.factor,
    required this.maxAbsImpact,
    required this.delayMs,
  });

  final ShapFactor factor;
  final double maxAbsImpact;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    final ratio = (factor.impact.abs() / maxAbsImpact).clamp(0.12, 1.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return MergeSemantics(
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  factor.featureName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySecondary.copyWith(
                    fontWeight: FontWeight.w400,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  factor.displayValue,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Balanced diverging bar layout: 50% left (lowers risk), 1.2px axis, 50% right (raises risk).
                const axisWidth = 1.2;
                const labelReserve = 46.0;
                const barGap = 5.0;
                final halfWidth =
                    ((constraints.maxWidth - axisWidth) / 2).clamp(24.0, double.infinity);
                final maxBarWidth =
                    (halfWidth - labelReserve - barGap).clamp(6.0, halfWidth);
                final barWidth =
                    (maxBarWidth * ratio).clamp(6.0, maxBarWidth);

                return TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: reduceMotion ? barWidth : 6.0,
                    end: barWidth,
                  ),
                  duration: Duration(milliseconds: 520 + delayMs),
                  curve: Curves.easeOutCubic,
                  builder: (context, animBarWidth, _) {
                    return Row(
                      children: [
                        SizedBox(
                          width: halfWidth,
                          child: factor.raisesRisk
                              ? const SizedBox.shrink()
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        factor.formattedImpact,
                                        maxLines: 1,
                                        softWrap: false,
                                        overflow: TextOverflow.fade,
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: barGap),
                                    Container(
                                      width: animBarWidth,
                                      height: 16,
                                      decoration: BoxDecoration(
                                        color: AppColors.shapLowersRisk,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        Container(
                          width: axisWidth,
                          height: 30,
                          color: AppColors.divider,
                        ),
                        Expanded(
                          child: factor.raisesRisk
                              ? Row(
                                  children: [
                                    Container(
                                      width: animBarWidth,
                                      height: 17,
                                      decoration: BoxDecoration(
                                        color: AppColors.riskHigh,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    const SizedBox(width: barGap),
                                    Flexible(
                                      child: Text(
                                        factor.formattedImpact,
                                        maxLines: 1,
                                        softWrap: false,
                                        overflow: TextOverflow.fade,
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportActionButton extends StatelessWidget {
  const _ExportActionButton({
    required this.exportPhase,
    required this.onExport,
  });

  final ExportPhase exportPhase;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final isPreparing = exportPhase == ExportPhase.preparing;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: isPreparing
          ? Container(
              key: const ValueKey('preparing'),
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primarySubtleTint,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.riskLow,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Preparing',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.riskLow,
                    ),
                  ),
                ],
              ),
            )
          : SizedBox(
              key: const ValueKey('export'),
              height: 48,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onExport,
                child: const Text(
                  'Export Report',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
    );
  }
}
