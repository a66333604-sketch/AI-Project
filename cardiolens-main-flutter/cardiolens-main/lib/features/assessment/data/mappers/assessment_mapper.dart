import '../../../../core/utils/clinical_feature_mapper.dart';
import '../../../../core/utils/date_formatter.dart';
import '../models/assessment_dtos.dart';
import '../models/assessment_input.dart';
import '../models/assessment_result.dart';
import '../models/shap_factor.dart';

/// Maps OpenAPI assessment DTOs into domain [AssessmentResult] models.
abstract final class AssessmentMapper {
  static const int defaultStabilityPercent = 94;
  static const int defaultPerturbationRuns = 100;

  static AssessmentResult fromSavedPrediction(
    SavedPredictionResponseDto dto, {
    required AssessmentInput input,
    int stabilityPercent = defaultStabilityPercent,
    int perturbationRuns = defaultPerturbationRuns,
  }) {
    final createdAt = DateFormatter.parseIso(dto.createdAt);
    return AssessmentResult(
      id: dto.id,
      patientId: DateFormatter.formatPatientLabel(dto.patientId),
      timestampLabel: DateFormatter.formatRelativeTimestamp(createdAt),
      createdAt: createdAt,
      probability: dto.probabilities.disease,
      riskLevel: RiskLevel.fromApi(dto.riskLevel),
      shapFactors: _mapShapFactors(dto.explanation, input: input),
      stabilityPercent: stabilityPercent,
      perturbationRuns: perturbationRuns,
      input: input,
      modelName: dto.model,
      modelSha256: dto.modelSha256,
      disclaimer: dto.disclaimer.isEmpty ? null : dto.disclaimer,
      prediction: dto.prediction,
      noDiseaseProbability: dto.probabilities.noDisease,
      baseLogOdds: dto.explanation?.baseLogOdds,
      predictionLogOdds: dto.explanation?.predictionLogOdds,
      hasFullDetails: true,
    );
  }

  static AssessmentResult fromSummary(
    AssessmentSummaryDto dto, {
    int stabilityPercent = defaultStabilityPercent,
    int perturbationRuns = defaultPerturbationRuns,
  }) {
    final createdAt = DateFormatter.parseIso(dto.createdAt);
    return AssessmentResult(
      id: dto.id,
      patientId: DateFormatter.formatPatientLabel(dto.patientId),
      timestampLabel: DateFormatter.formatRelativeTimestamp(createdAt),
      createdAt: createdAt,
      probability: dto.probability,
      riskLevel: RiskLevel.fromApi(dto.riskLevel),
      shapFactors: _mapShapFactors(dto.explanation),
      stabilityPercent: stabilityPercent,
      perturbationRuns: perturbationRuns,
      input: const AssessmentInput(),
      modelName: dto.model,
      baseLogOdds: dto.explanation?.baseLogOdds,
      predictionLogOdds: dto.explanation?.predictionLogOdds,
      hasFullDetails: false,
    );
  }

  static AssessmentResult fromDetail(
    AssessmentDetailDto dto, {
    int stabilityPercent = defaultStabilityPercent,
    int perturbationRuns = defaultPerturbationRuns,
  }) {
    final createdAt = DateFormatter.parseIso(dto.createdAt);
    final input = ClinicalFeatureMapper.fromInputDataJson(dto.inputData);
    return AssessmentResult(
      id: dto.id,
      patientId: DateFormatter.formatPatientLabel(dto.patientId),
      timestampLabel: DateFormatter.formatRelativeTimestamp(createdAt),
      createdAt: createdAt,
      probability: dto.probabilities.disease,
      riskLevel: RiskLevel.fromApi(dto.riskLevel),
      shapFactors: _mapShapFactors(dto.explanation, input: input),
      stabilityPercent: stabilityPercent,
      perturbationRuns: perturbationRuns,
      input: input,
      modelName: dto.model,
      modelSha256: dto.modelSha256,
      disclaimer: dto.disclaimer,
      prediction: dto.prediction,
      noDiseaseProbability: dto.probabilities.noDisease,
      baseLogOdds: dto.explanation?.baseLogOdds,
      predictionLogOdds: dto.explanation?.predictionLogOdds,
      hasFullDetails: true,
    );
  }

  static List<ShapFactor> _mapShapFactors(
    LocalExplanationDto? explanation, {
    AssessmentInput? input,
  }) {
    if (explanation == null || explanation.contributions.isEmpty) {
      return const <ShapFactor>[];
    }

    final sorted = List<ShapContributionDto>.from(explanation.contributions)
      ..sort((a, b) => b.shapValue.abs().compareTo(a.shapValue.abs()));

    return sorted.map((c) {
      final label = ClinicalFeatureMapper.humanizeFeatureName(c.feature);
      final value = input != null
          ? ClinicalFeatureMapper.displayValueForFeature(c.feature, input)
          : c.feature;
      return ShapFactor(
        featureName: label,
        displayValue: value,
        impact: c.shapValue,
      );
    }).toList(growable: false);
  }
}
