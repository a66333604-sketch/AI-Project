import 'package:equatable/equatable.dart';

/// Matches OpenAPI `TestMetrics`.
class TestMetricsDto extends Equatable {
  const TestMetricsDto({
    required this.accuracy,
    required this.precision,
    required this.recall,
    required this.f1,
    required this.rocAuc,
    required this.falseNegatives,
    required this.falsePositives,
  });

  final double accuracy;
  final double precision;
  final double recall;
  final double f1;
  final double rocAuc;
  final int falseNegatives;
  final int falsePositives;

  factory TestMetricsDto.fromJson(Map<String, dynamic> json) {
    return TestMetricsDto(
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0.0,
      precision: (json['precision'] as num?)?.toDouble() ?? 0.0,
      recall: (json['recall'] as num?)?.toDouble() ?? 0.0,
      f1: (json['f1'] as num?)?.toDouble() ?? 0.0,
      rocAuc: (json['roc_auc'] as num?)?.toDouble() ?? 0.0,
      falseNegatives: (json['false_negatives'] as num?)?.toInt() ?? 0,
      falsePositives: (json['false_positives'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        accuracy,
        precision,
        recall,
        f1,
        rocAuc,
        falseNegatives,
        falsePositives,
      ];
}

/// Matches OpenAPI `BaselineMetrics`.
class BaselineMetricsDto extends Equatable {
  const BaselineMetricsDto({
    required this.model,
    required this.testMetrics,
  });

  final String model;
  final TestMetricsDto testMetrics;

  factory BaselineMetricsDto.fromJson(Map<String, dynamic> json) {
    return BaselineMetricsDto(
      model: (json['model'] as String? ?? 'Baseline').trim(),
      testMetrics: TestMetricsDto.fromJson(
        Map<String, dynamic>.from(json['test_metrics'] as Map),
      ),
    );
  }

  @override
  List<Object?> get props => [model, testMetrics];
}

/// Matches OpenAPI `GlobalShapFeature`.
class GlobalShapFeatureDto extends Equatable {
  const GlobalShapFeatureDto({
    required this.feature,
    required this.meanAbsShap,
  });

  final String feature;
  final double meanAbsShap;

  factory GlobalShapFeatureDto.fromJson(Map<String, dynamic> json) {
    return GlobalShapFeatureDto(
      feature: (json['feature'] as String? ?? '').trim(),
      meanAbsShap: (json['mean_abs_shap'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [feature, meanAbsShap];
}

/// Matches OpenAPI `GlobalShap`.
class GlobalShapDto extends Equatable {
  const GlobalShapDto({
    required this.method,
    required this.units,
    required this.reference,
    required this.evaluationSamples,
    required this.features,
    required this.top5,
  });

  final String method;
  final String units;
  final String reference;
  final int evaluationSamples;
  final List<GlobalShapFeatureDto> features;
  final List<GlobalShapFeatureDto> top5;

  factory GlobalShapDto.fromJson(Map<String, dynamic> json) {
    List<GlobalShapFeatureDto> parseList(dynamic raw) {
      if (raw is! List) return const <GlobalShapFeatureDto>[];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (e) => GlobalShapFeatureDto.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(growable: false);
    }

    return GlobalShapDto(
      method: (json['method'] as String? ?? '').trim(),
      units: (json['units'] as String? ?? 'log_odds').trim(),
      reference: (json['reference'] as String? ?? '').trim(),
      evaluationSamples: (json['evaluation_samples'] as num?)?.toInt() ?? 0,
      features: parseList(json['features']),
      top5: parseList(json['top_5']),
    );
  }

  @override
  List<Object?> get props => [
        method,
        units,
        reference,
        evaluationSamples,
        features,
        top5,
      ];
}

/// Matches OpenAPI `ExplanationStability`.
class ExplanationStabilityDto extends Equatable {
  const ExplanationStabilityDto({
    required this.status,
    required this.method,
    required this.topK,
    required this.perturbationFractionOfTrainingIqr,
    required this.perturbedFeatures,
    required this.testSamples,
    required this.samplesWithValidTrials,
    required this.trials,
    required this.unchangedTrials,
    required this.stabilityRate,
    required this.acceptanceStatus,
  });

  final String status;
  final String method;
  final int topK;
  final double perturbationFractionOfTrainingIqr;
  final List<String> perturbedFeatures;
  final int testSamples;
  final int samplesWithValidTrials;
  final int trials;
  final int unchangedTrials;
  final double? stabilityRate;
  final String acceptanceStatus;

  int get stabilityPercent =>
      ((stabilityRate ?? 0.0) * 100).round().clamp(0, 100);

  factory ExplanationStabilityDto.fromJson(Map<String, dynamic> json) {
    final rawFeatures =
        json['perturbed_features'] as List<dynamic>? ?? const <dynamic>[];
    return ExplanationStabilityDto(
      status: (json['status'] as String? ?? '').trim(),
      method: (json['method'] as String? ?? '').trim(),
      topK: (json['top_k'] as num?)?.toInt() ?? 0,
      perturbationFractionOfTrainingIqr:
          (json['perturbation_fraction_of_training_iqr'] as num?)?.toDouble() ??
              0.0,
      perturbedFeatures:
          rawFeatures.map((e) => e.toString()).toList(growable: false),
      testSamples: (json['test_samples'] as num?)?.toInt() ?? 0,
      samplesWithValidTrials:
          (json['samples_with_valid_trials'] as num?)?.toInt() ?? 0,
      trials: (json['trials'] as num?)?.toInt() ?? 0,
      unchangedTrials: (json['unchanged_trials'] as num?)?.toInt() ?? 0,
      stabilityRate: (json['stability_rate'] as num?)?.toDouble(),
      acceptanceStatus: (json['acceptance_status'] as String? ?? '').trim(),
    );
  }

  @override
  List<Object?> get props => [
        status,
        method,
        topK,
        perturbationFractionOfTrainingIqr,
        perturbedFeatures,
        testSamples,
        samplesWithValidTrials,
        trials,
        unchangedTrials,
        stabilityRate,
        acceptanceStatus,
      ];
}

/// Matches OpenAPI `RecallGroup`.
class RecallGroupDto extends Equatable {
  const RecallGroupDto({
    required this.group,
    required this.sampleCount,
    required this.positiveCount,
    required this.truePositives,
    required this.recall,
    required this.smallPositiveSupport,
  });

  final String group;
  final int sampleCount;
  final int positiveCount;
  final int truePositives;
  final double? recall;
  final bool smallPositiveSupport;

  factory RecallGroupDto.fromJson(Map<String, dynamic> json) {
    return RecallGroupDto(
      group: (json['group'] as String? ?? '').trim(),
      sampleCount: (json['sample_count'] as num?)?.toInt() ?? 0,
      positiveCount: (json['positive_count'] as num?)?.toInt() ?? 0,
      truePositives: (json['true_positives'] as num?)?.toInt() ?? 0,
      recall: (json['recall'] as num?)?.toDouble(),
      smallPositiveSupport: json['small_positive_support'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
        group,
        sampleCount,
        positiveCount,
        truePositives,
        recall,
        smallPositiveSupport,
      ];
}

/// Matches OpenAPI `SubgroupEvaluation`.
class SubgroupEvaluationDto extends Equatable {
  const SubgroupEvaluationDto({
    required this.groups,
    required this.recallGap,
    required this.status,
    required this.smallSupportWarning,
  });

  final List<RecallGroupDto> groups;
  final double? recallGap;
  final String status;
  final bool smallSupportWarning;

  int get gapPoints => ((recallGap ?? 0.0) * 100).round();

  factory SubgroupEvaluationDto.fromJson(Map<String, dynamic> json) {
    final rawGroups = json['groups'] as List<dynamic>? ?? const <dynamic>[];
    return SubgroupEvaluationDto(
      groups: rawGroups
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => RecallGroupDto.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      recallGap: (json['recall_gap'] as num?)?.toDouble(),
      status: (json['status'] as String? ?? '').trim(),
      smallSupportWarning: json['small_support_warning'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [groups, recallGap, status, smallSupportWarning];
}

/// Matches OpenAPI `BiasCheck`.
class BiasCheckDto extends Equatable {
  const BiasCheckDto({
    required this.metric,
    required this.sex,
    required this.age,
    required this.ageCutoff,
    required this.smallPositiveSupportThreshold,
    required this.maxRecallGap,
    required this.acceptanceStatus,
    required this.limitation,
  });

  final String metric;
  final SubgroupEvaluationDto sex;
  final SubgroupEvaluationDto age;
  final int ageCutoff;
  final int smallPositiveSupportThreshold;
  final double? maxRecallGap;
  final String acceptanceStatus;
  final String limitation;

  int get maxGapPoints => ((maxRecallGap ?? 0.0) * 100).round();

  factory BiasCheckDto.fromJson(Map<String, dynamic> json) {
    return BiasCheckDto(
      metric: (json['metric'] as String? ?? 'recall').trim(),
      sex: SubgroupEvaluationDto.fromJson(
        Map<String, dynamic>.from(json['sex'] as Map),
      ),
      age: SubgroupEvaluationDto.fromJson(
        Map<String, dynamic>.from(json['age'] as Map),
      ),
      ageCutoff: (json['age_cutoff'] as num?)?.toInt() ?? 55,
      smallPositiveSupportThreshold:
          (json['small_positive_support_threshold'] as num?)?.toInt() ?? 0,
      maxRecallGap: (json['max_recall_gap'] as num?)?.toDouble(),
      acceptanceStatus: (json['acceptance_status'] as String? ?? '').trim(),
      limitation: (json['limitation'] as String? ?? '').trim(),
    );
  }

  @override
  List<Object?> get props => [
        metric,
        sex,
        age,
        ageCutoff,
        smallPositiveSupportThreshold,
        maxRecallGap,
        acceptanceStatus,
        limitation,
      ];
}

/// Matches OpenAPI `ReviewCheck` / `PerformanceReviewCheck`.
class ReviewCheckDto extends Equatable {
  const ReviewCheckDto({
    required this.status,
    required this.acceptanceStatus,
    this.metric,
  });

  final String status;
  final String acceptanceStatus;
  final String? metric;

  bool get isPassed {
    final normalized = status.toLowerCase();
    return normalized == 'passed' ||
        normalized == 'pass' ||
        normalized == 'ok' ||
        normalized == 'low_gap';
  }

  String get displayStatus {
    if (status.isEmpty) return 'Reviewed';
    return status
        .split('_')
        .where((s) => s.isNotEmpty)
        .map((s) => '${s[0].toUpperCase()}${s.substring(1)}')
        .join(' ');
  }

  factory ReviewCheckDto.fromJson(Map<String, dynamic> json) {
    return ReviewCheckDto(
      status: (json['status'] as String? ?? '').trim(),
      acceptanceStatus: (json['acceptance_status'] as String? ?? '').trim(),
      metric: (json['metric'] as String?)?.trim(),
    );
  }

  @override
  List<Object?> get props => [status, acceptanceStatus, metric];
}

/// Matches OpenAPI `ReviewChecklist`.
class ReviewChecklistDto extends Equatable {
  const ReviewChecklistDto({
    required this.performanceVsBaseline,
    required this.explanationStability,
    required this.biasByAgeAndSex,
  });

  final ReviewCheckDto performanceVsBaseline;
  final ReviewCheckDto explanationStability;
  final ReviewCheckDto biasByAgeAndSex;

  factory ReviewChecklistDto.fromJson(Map<String, dynamic> json) {
    return ReviewChecklistDto(
      performanceVsBaseline: ReviewCheckDto.fromJson(
        Map<String, dynamic>.from(json['performance_vs_baseline'] as Map),
      ),
      explanationStability: ReviewCheckDto.fromJson(
        Map<String, dynamic>.from(json['explanation_stability'] as Map),
      ),
      biasByAgeAndSex: ReviewCheckDto.fromJson(
        Map<String, dynamic>.from(json['bias_by_age_and_sex'] as Map),
      ),
    );
  }

  @override
  List<Object?> get props => [
        performanceVsBaseline,
        explanationStability,
        biasByAgeAndSex,
      ];
}

/// Matches OpenAPI `AuditReportStatus` (present for Auditor in `/api/model-info`).
class AuditReportStatusDto extends Equatable {
  const AuditReportStatusDto({
    required this.status,
    this.lastExportedAt,
  });

  final String status;
  final String? lastExportedAt;

  bool get isExported => status.toLowerCase() == 'exported';

  factory AuditReportStatusDto.fromJson(Map<String, dynamic> json) {
    return AuditReportStatusDto(
      status: (json['status'] as String? ?? 'not_exported').trim(),
      lastExportedAt: (json['last_exported_at'] as String?)?.trim(),
    );
  }

  @override
  List<Object?> get props => [status, lastExportedAt];
}

/// Matches both OpenAPI `ModelInfoResponse` (Doctor) and
/// `AuditorModelInfoResponse` (Auditor, where [auditReport] is populated).
class ModelInfoResponseDto extends Equatable {
  const ModelInfoResponseDto({
    required this.schemaVersion,
    required this.generatedAt,
    required this.modelName,
    required this.modelSha256,
    required this.selectionMetric,
    required this.datasetName,
    required this.datasetSize,
    required this.trainingSamples,
    required this.testingSamples,
    required this.cvRocAuc,
    required this.testMetrics,
    required this.baseline,
    required this.globalShap,
    required this.explanationStability,
    required this.biasCheck,
    required this.reviewChecklist,
    required this.limitations,
    this.auditReport,
  });

  final String schemaVersion;
  final String generatedAt;
  final String modelName;
  final String modelSha256;
  final String selectionMetric;
  final String datasetName;
  final int datasetSize;
  final int trainingSamples;
  final int testingSamples;
  final double cvRocAuc;
  final TestMetricsDto testMetrics;
  final BaselineMetricsDto baseline;
  final GlobalShapDto globalShap;
  final ExplanationStabilityDto explanationStability;
  final BiasCheckDto biasCheck;
  final ReviewChecklistDto reviewChecklist;
  final List<String> limitations;
  final AuditReportStatusDto? auditReport;

  factory ModelInfoResponseDto.fromJson(Map<String, dynamic> json) {
    final rawLimitations =
        json['limitations'] as List<dynamic>? ?? const <dynamic>[];
    final rawAuditReport = json['audit_report'];

    return ModelInfoResponseDto(
      schemaVersion: (json['schema_version'] as String? ?? '1.0').trim(),
      generatedAt: (json['generated_at'] as String? ?? '').trim(),
      modelName: (json['model_name'] as String? ?? 'Logistic Regression').trim(),
      modelSha256: (json['model_sha256'] as String? ?? '').trim(),
      selectionMetric:
          (json['selection_metric'] as String? ?? 'training_cv_roc_auc').trim(),
      datasetName: (json['dataset_name'] as String? ?? '').trim(),
      datasetSize: (json['dataset_size'] as num?)?.toInt() ?? 0,
      trainingSamples: (json['training_samples'] as num?)?.toInt() ?? 0,
      testingSamples: (json['testing_samples'] as num?)?.toInt() ?? 0,
      cvRocAuc: (json['cv_roc_auc'] as num?)?.toDouble() ?? 0.0,
      testMetrics: TestMetricsDto.fromJson(
        Map<String, dynamic>.from(json['test_metrics'] as Map),
      ),
      baseline: BaselineMetricsDto.fromJson(
        Map<String, dynamic>.from(json['baseline'] as Map),
      ),
      globalShap: GlobalShapDto.fromJson(
        Map<String, dynamic>.from(json['global_shap'] as Map),
      ),
      explanationStability: ExplanationStabilityDto.fromJson(
        Map<String, dynamic>.from(json['explanation_stability'] as Map),
      ),
      biasCheck: BiasCheckDto.fromJson(
        Map<String, dynamic>.from(json['bias_check'] as Map),
      ),
      reviewChecklist: ReviewChecklistDto.fromJson(
        Map<String, dynamic>.from(json['review_checklist'] as Map),
      ),
      limitations:
          rawLimitations.map((e) => e.toString()).toList(growable: false),
      auditReport: rawAuditReport is Map
          ? AuditReportStatusDto.fromJson(
              Map<String, dynamic>.from(rawAuditReport),
            )
          : null,
    );
  }

  @override
  List<Object?> get props => [
        schemaVersion,
        generatedAt,
        modelName,
        modelSha256,
        selectionMetric,
        datasetName,
        datasetSize,
        trainingSamples,
        testingSamples,
        cvRocAuc,
        testMetrics,
        baseline,
        globalShap,
        explanationStability,
        biasCheck,
        reviewChecklist,
        limitations,
        auditReport,
      ];
}

/// Matches OpenAPI `ModelComparisonEntry`.
class ModelComparisonEntryDto extends Equatable {
  const ModelComparisonEntryDto({
    required this.model,
    required this.selected,
    required this.cvRocAuc,
    required this.testMetrics,
  });

  final String model;
  final bool selected;
  final double? cvRocAuc;
  final TestMetricsDto testMetrics;

  factory ModelComparisonEntryDto.fromJson(Map<String, dynamic> json) {
    return ModelComparisonEntryDto(
      model: (json['model'] as String? ?? '').trim(),
      selected: json['selected'] as bool? ?? false,
      cvRocAuc: (json['cv_roc_auc'] as num?)?.toDouble(),
      testMetrics: TestMetricsDto.fromJson(
        Map<String, dynamic>.from(json['test_metrics'] as Map),
      ),
    );
  }

  @override
  List<Object?> get props => [model, selected, cvRocAuc, testMetrics];
}

/// Matches OpenAPI `ModelComparisonResponse` from `GET /api/model-comparison`.
class ModelComparisonResponseDto extends Equatable {
  const ModelComparisonResponseDto({
    required this.selectedModel,
    required this.selectionMetric,
    required this.comparisonSort,
    required this.models,
  });

  final String selectedModel;
  final String selectionMetric;
  final String comparisonSort;
  final List<ModelComparisonEntryDto> models;

  factory ModelComparisonResponseDto.fromJson(Map<String, dynamic> json) {
    final rawModels = json['models'] as List<dynamic>? ?? const <dynamic>[];
    return ModelComparisonResponseDto(
      selectedModel: (json['selected_model'] as String? ?? '').trim(),
      selectionMetric:
          (json['selection_metric'] as String? ?? 'training_cv_roc_auc').trim(),
      comparisonSort:
          (json['comparison_sort'] as String? ?? 'test_recall_desc').trim(),
      models: rawModels
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (e) =>
                ModelComparisonEntryDto.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(growable: false),
    );
  }

  @override
  List<Object?> get props => [
        selectedModel,
        selectionMetric,
        comparisonSort,
        models,
      ];
}
