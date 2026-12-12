import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/di/service_locator.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/app_back_header.dart';
import '../../../core/widgets/risk_badge.dart';
import '../../assessment/data/models/assessment_result.dart';
import '../../assessment/view_model/assessment_cubit.dart';

/// Case Details screen:
/// History/Dashboard -> Select case -> `GET /api/assessments/{id}` -> View SHAP.
class CaseDetailView extends StatefulWidget {
  const CaseDetailView({
    super.key,
    required this.assessment,
  });

  final AssessmentResult assessment;

  @override
  State<CaseDetailView> createState() => _CaseDetailViewState();
}

class _CaseDetailViewState extends State<CaseDetailView> {
  late AssessmentResult _assessment;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _assessment = widget.assessment;
    if (!_assessment.hasFullDetails && _assessment.id != null) {
      _loadFullDetail(_assessment.id!);
    }
  }

  Future<void> _loadFullDetail(int id) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final detail = await ServiceLocator.instance.assessmentRepository
          .getAssessmentDetail(id);
      if (!mounted) return;
      setState(() {
        _assessment = detail;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not load full case details. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final input = _assessment.input;
    final parameters = <(String, String)>[
      ('Age', input.ageText.isEmpty ? '-' : '${input.ageText} years'),
      ('Sex', input.sex ?? '-'),
      ('Chest Pain Type', input.chestPainType ?? '-'),
      (
        'Resting BP',
        input.restingBpText.isEmpty ? '-' : '${input.restingBpText} mm Hg',
      ),
      (
        'Cholesterol',
        input.cholesterolText.isEmpty ? '-' : '${input.cholesterolText} mg/dl',
      ),
      ('Fasting Sugar > 120', input.fastingSugarOver120 ?? '-'),
      ('Resting ECG', input.restingEcg ?? '-'),
      (
        'Max Heart Rate',
        input.maxHeartRateText.isEmpty ? '-' : '${input.maxHeartRateText} bpm',
      ),
      ('Exercise Angina', input.exerciseAngina ?? '-'),
      (
        'ST Depression',
        input.stDepressionText.isEmpty ? '-' : input.stDepressionText,
      ),
      ('ST Slope', input.stSlope ?? '-'),
      ('Major Vessels', input.majorVessels ?? '-'),
      ('Thalassemia', input.thalassemia ?? '-'),
    ];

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
                          title: 'Case Details',
                          subtitle:
                              '${_assessment.patientId} · ${_assessment.timestampLabel}',
                          onBack: () => context.pop(),
                        ),
                        const SizedBox(height: 18),

                        // Risk Overview Card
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
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Predicted Risk',
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                      const SizedBox(height: 8),
                                      RiskBadge(
                                        level: _assessment.riskLevel,
                                        text: _assessment.riskLevel.fullLabel,
                                        large: true,
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${_assessment.probabilityPercent}%',
                                      style: AppTextStyles.heroTitle.copyWith(
                                        fontSize: 30,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Text(
                                      _assessment.modelName ??
                                          'Stability ${_assessment.stabilityPercent}%',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 36),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        else if (_errorMessage != null)
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodySecondary,
                                ),
                                const SizedBox(height: 10),
                                ElevatedButton(
                                  onPressed: _assessment.id == null
                                      ? null
                                      : () => _loadFullDetail(_assessment.id!),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          )
                        else
                          // Recorded Clinical Parameters
                          AnimatedEntrance(
                            delay: const Duration(milliseconds: 90),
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
                                    'Clinical Parameters',
                                    style: AppTextStyles.cardTitle,
                                  ),
                                  const SizedBox(height: 12),
                                  for (int i = 0; i < parameters.length; i++) ...[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 7,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              parameters[i].$1,
                                              style: AppTextStyles.bodySecondary,
                                            ),
                                          ),
                                          Text(
                                            parameters[i].$2,
                                            style: AppTextStyles.body.copyWith(
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (i != parameters.length - 1)
                                      const Divider(
                                        height: 1,
                                        color: AppColors.border,
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // View SHAP CTA
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () {
                              context
                                  .read<AssessmentCubit>()
                                  .openExistingCase(_assessment);
                              context.push('/assessment/result');
                            },
                      icon: const Icon(Icons.bar_chart_rounded),
                      label: const Text('View SHAP Explanation'),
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
