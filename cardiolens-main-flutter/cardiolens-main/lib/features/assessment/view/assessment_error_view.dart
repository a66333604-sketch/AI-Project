import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../view_model/assessment_cubit.dart';

class AssessmentErrorView extends StatelessWidget {
  const AssessmentErrorView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  // Soft Red Warning Circle
                  AnimatedEntrance(
                    child: Container(
                      width: 176,
                      height: 176,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.riskHighText.withValues(alpha: 0.13),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.warning_rounded,
                        size: 94,
                        color: AppColors.riskHighText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 90),
                    child: Semantics(
                      liveRegion: true,
                      container: true,
                      child: Column(
                        children: [
                          Text(
                            "Couldn't complete the analysis",
                            textAlign: TextAlign.center,
                            style: AppTextStyles.screenTitle.copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            context.select(
                                  (AssessmentCubit c) =>
                                      c.state.analysisErrorMessage,
                                ) ??
                                'Check your connection and try again, your inputs are saved',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.subtitle.copyWith(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),

                  // 3-Step Error Status List matching Figma
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 160),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.riskLow,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Inputs Validated',
                                style: AppTextStyles.subtitle.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.surface,
                                  border: Border.all(
                                    color: AppColors.riskHighText,
                                    width: 2.2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: AppColors.riskHighText,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  'Running the model request failed',
                                  style: AppTextStyles.subtitle.copyWith(
                                    color: AppColors.riskHighText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.surface,
                                  border: Border.all(
                                    color: AppColors.textSecondary
                                        .withValues(alpha: 0.45),
                                    width: 1.8,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Calculating Explanations',
                                style: AppTextStyles.subtitle,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 3),

                  // Try Again & Back to form buttons
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 220),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () {
                              context.read<AssessmentCubit>().retryAnalysis();
                              context.pushReplacement('/assessment/loading');
                            },
                            child: const Text(
                              'Try Again',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: () {
                              context
                                  .read<AssessmentCubit>()
                                  .backToFormPreservingInputs();
                              context.pop();
                            },
                            child: const Text(
                              'Back to form',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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
