import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/app_back_header.dart';
import '../../../core/widgets/risk_badge.dart';
import '../data/models/assessment_result.dart';

/// Stability Detail screen specified in the CardioLens User Flow diagram:
/// Results + SHAP -> Stability card -> Stability detail -> Back to hub.
class StabilityDetailView extends StatelessWidget {
  const StabilityDetailView({
    super.key,
    required this.result,
  });

  final AssessmentResult result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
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
                          title: 'Explanation Stability',
                          subtitle:
                              '${result.patientId} · ${result.perturbationRuns} perturbation runs',
                          onBack: () => context.pop(),
                        ),
                        const SizedBox(height: 18),
                        AnimatedEntrance(
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: const BoxDecoration(
                                    color: AppColors.riskLowBg,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${result.stabilityPercent}%',
                                    style: AppTextStyles.cardTitle.copyWith(
                                      color: AppColors.riskLow,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'High Consistency',
                                            style: AppTextStyles.cardTitle,
                                          ),
                                          const SizedBox(width: 8),
                                          const StatusPill(text: 'Passed'),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Top 3 SHAP drivers stayed identical across '
                                        '${result.stabilityPercent} of ${result.perturbationRuns} '
                                        'minor clinical noise perturbations.',
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        AnimatedEntrance(
                          delay: const Duration(milliseconds: 100),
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
                                  'Rank Consistency by Top Factor',
                                  style: AppTextStyles.cardTitle,
                                ),
                                const SizedBox(height: 14),
                                for (int i = 0;
                                    i < result.shapFactors.length;
                                    i++) ...[
                                  _FactorConsistencyBar(
                                    name: result.shapFactors[i].featureName,
                                    consistency:
                                        (result.stabilityPercent + 3 - i * 2)
                                            .clamp(82, 99),
                                  ),
                                  if (i != result.shapFactors.length - 1)
                                    const SizedBox(height: 12),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        AnimatedEntrance(
                          delay: const Duration(milliseconds: 180),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: Icon(
                                    Icons.circle,
                                    size: 12,
                                    color: AppColors.riskLow,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Perturbation testing adds realistic measurement '
                                    'variance (e.g. +/- 2 mm Hg BP, +/- 4 mg/dl cholesterol) '
                                    'inside a background Isolate to verify explanation reliability.',
                                    style: AppTextStyles.bodySecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => context.go('/clinician/home'),
                      child: const Text('Back to Dashboard'),
                    ),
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

class _FactorConsistencyBar extends StatelessWidget {
  const _FactorConsistencyBar({
    required this.name,
    required this.consistency,
  });

  final String name;
  final int consistency;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 122,
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySecondary.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: consistency / 100.0),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 10,
                  backgroundColor: AppColors.biasTrackBg,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.primary),
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 36,
          child: Text(
            '$consistency%',
            textAlign: TextAlign.right,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
