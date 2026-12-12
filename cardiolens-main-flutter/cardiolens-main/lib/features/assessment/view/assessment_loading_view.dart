import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/brand_logo.dart';
import '../view_model/assessment_cubit.dart';
import '../view_model/assessment_state.dart';

class AssessmentLoadingView extends StatelessWidget {
  const AssessmentLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.read<AssessmentCubit>().cancelAnalysis();
          context.pop();
        }
      },
      child: BlocConsumer<AssessmentCubit, AssessmentState>(
        listenWhen: (p, c) => p.phase != c.phase,
        listener: (context, state) {
          if (state.phase == AssessmentPhase.result) {
            context.pushReplacement('/assessment/result');
          } else if (state.phase == AssessmentPhase.error) {
            context.pushReplacement('/assessment/error');
          }
        },
        builder: (context, state) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 28,
                    ),
                    child: Column(
                      children: [
                        const Spacer(flex: 2),
                        // Pulsing Heart Emblem in Soft Teal Aura
                        Container(
                          width: 176,
                          height: 176,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color:
                                AppColors.primaryLight.withValues(alpha: 0.14),
                          ),
                          alignment: Alignment.center,
                          child: const CardioLensHeartIcon(
                            width: 116,
                            pulse: true,
                          ),
                        ),
                        const SizedBox(height: 36),
                        Semantics(
                          liveRegion: true,
                          container: true,
                          child: Column(
                            children: [
                              Text(
                                'Analyzing Patient data',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.screenTitle.copyWith(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Running the model and computing SHAP explanations',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.subtitle.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 34),

                        // Smooth Animated Progress Bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0.15, end: state.progress),
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, _) {
                              return LinearProgressIndicator(
                                value: value,
                                minHeight: 11,
                                backgroundColor: AppColors.trackEmpty,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 36),

                        // 3-Step Live Checklist matching Figma
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _AnalysisStepRow(
                                label: 'Inputs Validated',
                                stepIndex: 1,
                                completedSteps: state.completedSteps,
                              ),
                              const SizedBox(height: 18),
                              _AnalysisStepRow(
                                label: 'Running the model',
                                stepIndex: 2,
                                completedSteps: state.completedSteps,
                              ),
                              const SizedBox(height: 18),
                              _AnalysisStepRow(
                                label: 'Calculating Explanations',
                                stepIndex: 3,
                                completedSteps: state.completedSteps,
                              ),
                            ],
                          ),
                        ),
                        const Spacer(flex: 3),

                        // Cancel Action
                        TextButton(
                          onPressed: () {
                            context.read<AssessmentCubit>().cancelAnalysis();
                            context.pop();
                          },
                          style: TextButton.styleFrom(
                            minimumSize: const Size(120, 48),
                            foregroundColor:
                                AppColors.textSecondary.withValues(alpha: 0.78),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AnalysisStepRow extends StatelessWidget {
  const _AnalysisStepRow({
    required this.label,
    required this.stepIndex,
    required this.completedSteps,
  });

  final String label;
  final int stepIndex;
  final int completedSteps;

  @override
  Widget build(BuildContext context) {
    final isDone = completedSteps >= stepIndex;
    final isActive = completedSteps + 1 == stepIndex;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: isDone
              ? const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.riskLow,
                  size: 24,
                )
              : isActive
                  ? const Padding(
                      padding: EdgeInsets.all(2),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.riskLow,
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface,
                        border: Border.all(
                          color: AppColors.textSecondary.withValues(alpha: 0.45),
                          width: 1.8,
                        ),
                      ),
                    ),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: AppTextStyles.subtitle.copyWith(
            color: isDone || isActive
                ? AppColors.textPrimary
                : AppColors.textSecondary,
            fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
