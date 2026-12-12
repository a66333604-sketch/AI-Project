import 'package:equatable/equatable.dart';

/// Matches OpenAPI `ShapContribution`.
class ShapContributionDto extends Equatable {
  const ShapContributionDto({
    required this.feature,
    required this.shapValue,
  });

  final String feature;
  final double shapValue;

  factory ShapContributionDto.fromJson(Map<String, dynamic> json) {
    return ShapContributionDto(
      feature: (json['feature'] as String? ?? '').trim(),
      shapValue: (json['shap_value'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [feature, shapValue];
}

/// Matches OpenAPI `LocalExplanation`.
class LocalExplanationDto extends Equatable {
  const LocalExplanationDto({
    required this.method,
    required this.units,
    required this.baseLogOdds,
    required this.predictionLogOdds,
    required this.contributions,
  });

  final String method;
  final String units;
  final double baseLogOdds;
  final double predictionLogOdds;
  final List<ShapContributionDto> contributions;

  static LocalExplanationDto? tryFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final rawContributions = json['contributions'];
    if (rawContributions is! List) return null;

    final contributions = rawContributions
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => ShapContributionDto.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);

    return LocalExplanationDto(
      method: (json['method'] as String? ?? 'independent_linear_shap_grouped')
          .trim(),
      units: (json['units'] as String? ?? 'log_odds').trim(),
      baseLogOdds: (json['base_log_odds'] as num?)?.toDouble() ?? 0.0,
      predictionLogOdds:
          (json['prediction_log_odds'] as num?)?.toDouble() ?? 0.0,
      contributions: contributions,
    );
  }

  @override
  List<Object?> get props => [
        method,
        units,
        baseLogOdds,
        predictionLogOdds,
        contributions,
      ];
}

/// Matches OpenAPI `PredictionProbabilities`.
class PredictionProbabilitiesDto extends Equatable {
  const PredictionProbabilitiesDto({
    required this.noDisease,
    required this.disease,
  });

  final double noDisease;
  final double disease;

  factory PredictionProbabilitiesDto.fromJson(Map<String, dynamic> json) {
    return PredictionProbabilitiesDto(
      noDisease: (json['no_disease'] as num?)?.toDouble() ?? 0.0,
      disease: (json['disease'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [noDisease, disease];
}

/// Matches OpenAPI `SavedPredictionResponse` from `POST /api/predict`.
class SavedPredictionResponseDto extends Equatable {
  const SavedPredictionResponseDto({
    required this.id,
    required this.patientId,
    required this.createdAt,
    required this.prediction,
    required this.probabilities,
    required this.riskLevel,
    required this.model,
    required this.modelSha256,
    required this.disclaimer,
    required this.explanation,
  });

  final int id;
  final String patientId;
  final String createdAt;
  final int prediction;
  final PredictionProbabilitiesDto probabilities;
  final String riskLevel;
  final String model;
  final String modelSha256;
  final String disclaimer;
  final LocalExplanationDto? explanation;

  factory SavedPredictionResponseDto.fromJson(Map<String, dynamic> json) {
    final probsMap = json['probabilities'];
    return SavedPredictionResponseDto(
      id: (json['id'] as num).toInt(),
      patientId: (json['patient_id'] as String? ?? '${json['id']}').trim(),
      createdAt: (json['created_at'] as String? ?? '').trim(),
      prediction: (json['prediction'] as num?)?.toInt() ?? 0,
      probabilities: probsMap is Map
          ? PredictionProbabilitiesDto.fromJson(
              Map<String, dynamic>.from(probsMap),
            )
          : const PredictionProbabilitiesDto(noDisease: 0.0, disease: 0.0),
      riskLevel: (json['risk_level'] as String? ?? 'LOW').trim(),
      model: (json['model'] as String? ?? 'Logistic Regression').trim(),
      modelSha256: (json['model_sha256'] as String? ?? '').trim(),
      disclaimer: (json['disclaimer'] as String? ?? '').trim(),
      explanation: LocalExplanationDto.tryFromJson(json['explanation']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        patientId,
        createdAt,
        prediction,
        probabilities,
        riskLevel,
        model,
        modelSha256,
        disclaimer,
        explanation,
      ];
}

/// Matches OpenAPI `AssessmentSummary` from `GET /api/assessments`.
class AssessmentSummaryDto extends Equatable {
  const AssessmentSummaryDto({
    required this.id,
    required this.patientId,
    required this.createdAt,
    required this.riskLevel,
    required this.model,
    required this.probability,
    this.explanation,
  });

  final int id;
  final String patientId;
  final String createdAt;
  final String riskLevel;
  final String model;
  final double probability;
  final LocalExplanationDto? explanation;

  factory AssessmentSummaryDto.fromJson(Map<String, dynamic> json) {
    return AssessmentSummaryDto(
      id: (json['id'] as num).toInt(),
      patientId: (json['patient_id'] as String? ?? '${json['id']}').trim(),
      createdAt: (json['created_at'] as String? ?? '').trim(),
      riskLevel: (json['risk_level'] as String? ?? 'LOW').trim(),
      model: (json['model'] as String? ?? 'Logistic Regression').trim(),
      probability: (json['probability'] as num?)?.toDouble() ?? 0.0,
      explanation: LocalExplanationDto.tryFromJson(json['explanation']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        patientId,
        createdAt,
        riskLevel,
        model,
        probability,
        explanation,
      ];
}

/// Matches OpenAPI `AssessmentPage` from `GET /api/assessments`.
class AssessmentPageDto extends Equatable {
  const AssessmentPageDto({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<AssessmentSummaryDto> items;
  final int total;
  final int limit;
  final int offset;

  factory AssessmentPageDto.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const <dynamic>[];
    final items = rawItems
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => AssessmentSummaryDto.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);

    return AssessmentPageDto(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      offset: (json['offset'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [items, total, limit, offset];
}

/// Matches OpenAPI `AssessmentDetail` from `GET /api/assessments/{id}`.
class AssessmentDetailDto extends Equatable {
  const AssessmentDetailDto({
    required this.id,
    required this.patientId,
    required this.createdAt,
    required this.riskLevel,
    required this.model,
    required this.inputData,
    required this.prediction,
    required this.probabilities,
    required this.modelSha256,
    this.explanation,
    this.disclaimer,
  });

  final int id;
  final String patientId;
  final String createdAt;
  final String riskLevel;
  final String model;
  final Map<String, dynamic> inputData;
  final int prediction;
  final PredictionProbabilitiesDto probabilities;
  final String modelSha256;
  final LocalExplanationDto? explanation;
  final String? disclaimer;

  factory AssessmentDetailDto.fromJson(Map<String, dynamic> json) {
    final probsMap = json['probabilities'];
    final rawInputs = json['input_data'];
    return AssessmentDetailDto(
      id: (json['id'] as num).toInt(),
      patientId: (json['patient_id'] as String? ?? '${json['id']}').trim(),
      createdAt: (json['created_at'] as String? ?? '').trim(),
      riskLevel: (json['risk_level'] as String? ?? 'LOW').trim(),
      model: (json['model'] as String? ?? 'Logistic Regression').trim(),
      inputData: rawInputs is Map
          ? Map<String, dynamic>.from(rawInputs)
          : const <String, dynamic>{},
      prediction: (json['prediction'] as num?)?.toInt() ?? 0,
      probabilities: probsMap is Map
          ? PredictionProbabilitiesDto.fromJson(
              Map<String, dynamic>.from(probsMap),
            )
          : const PredictionProbabilitiesDto(noDisease: 0.0, disease: 0.0),
      modelSha256: (json['model_sha256'] as String? ?? '').trim(),
      explanation: LocalExplanationDto.tryFromJson(json['explanation']),
      disclaimer: (json['disclaimer'] as String?)?.trim(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        patientId,
        createdAt,
        riskLevel,
        model,
        inputData,
        prediction,
        probabilities,
        modelSha256,
        explanation,
        disclaimer,
      ];
}
