import 'package:equatable/equatable.dart';

import 'assessment_input.dart';
import 'shap_factor.dart';

enum RiskLevel {
  low,
  moderate,
  high;

  String get label => switch (this) {
        RiskLevel.low => 'Low',
        RiskLevel.moderate => 'Moderate',
        RiskLevel.high => 'High',
      };

  String get fullLabel => switch (this) {
        RiskLevel.low => 'Low Risk',
        RiskLevel.moderate => 'Moderate Risk',
        RiskLevel.high => 'High Risk',
      };

  /// Matches OpenAPI enum `"LOW" | "MODERATE" | "HIGH"`.
  String get apiValue => switch (this) {
        RiskLevel.low => 'LOW',
        RiskLevel.moderate => 'MODERATE',
        RiskLevel.high => 'HIGH',
      };

  static RiskLevel fromApi(String raw) => switch (raw.trim().toUpperCase()) {
        'HIGH' => RiskLevel.high,
        'MODERATE' => RiskLevel.moderate,
        'LOW' => RiskLevel.low,
        _ => RiskLevel.low,
      };

  static RiskLevel fromProbability(double probability) {
    if (probability >= 0.65) return RiskLevel.high;
    if (probability >= 0.35) return RiskLevel.moderate;
    return RiskLevel.low;
  }
}

class AssessmentResult extends Equatable {
  const AssessmentResult({
    this.id,
    required this.patientId,
    required this.timestampLabel,
    required this.createdAt,
    required this.probability,
    required this.riskLevel,
    required this.shapFactors,
    required this.stabilityPercent,
    required this.perturbationRuns,
    required this.input,
    this.modelName,
    this.modelSha256,
    this.disclaimer,
    this.prediction,
    this.noDiseaseProbability,
    this.baseLogOdds,
    this.predictionLogOdds,
    this.hasFullDetails = true,
  });

  /// Backend database assessment ID (used for `GET /api/assessments/{id}`).
  final int? id;
  final String patientId;
  final String timestampLabel;
  final DateTime createdAt;

  /// Disease probability between 0.0 and 1.0 (e.g. 0.82 -> 82%).
  final double probability;
  final RiskLevel riskLevel;
  final List<ShapFactor> shapFactors;
  final int stabilityPercent;
  final int perturbationRuns;
  final AssessmentInput input;

  // Optional backend metadata
  final String? modelName;
  final String? modelSha256;
  final String? disclaimer;
  final int? prediction;
  final double? noDiseaseProbability;
  final double? baseLogOdds;
  final double? predictionLogOdds;

  /// `false` when hydrated from `GET /api/assessments` summary (missing `input_data`).
  final bool hasFullDetails;

  int get probabilityPercent => (probability * 100).round().clamp(0, 100);

  String get badgeText => '${riskLevel.label} - $probabilityPercent%';

  @override
  List<Object?> get props => [
        id,
        patientId,
        timestampLabel,
        createdAt,
        probability,
        riskLevel,
        shapFactors,
        stabilityPercent,
        perturbationRuns,
        input,
        modelName,
        modelSha256,
        disclaimer,
        prediction,
        noDiseaseProbability,
        baseLogOdds,
        predictionLogOdds,
        hasFullDetails,
      ];
}
