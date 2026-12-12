import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/clinical_feature_mapper.dart';
import 'models/model_insights_dtos.dart';

class ModelMetricCardData extends Equatable {
  const ModelMetricCardData({
    required this.title,
    required this.value,
    required this.baselineText,
    this.isPriority = false,
  });

  final String title;
  final String value;
  final String baselineText;
  final bool isPriority;

  @override
  List<Object?> get props => [title, value, baselineText, isPriority];
}

class GlobalShapFeature extends Equatable {
  const GlobalShapFeature({
    required this.name,
    required this.importance,
    required this.normalizedWidth,
  });

  final String name;
  final double importance;
  final double normalizedWidth;

  @override
  List<Object?> get props => [name, importance, normalizedWidth];
}

class ModelComparisonEntry extends Equatable {
  const ModelComparisonEntry({
    required this.name,
    required this.recall,
    required this.precision,
    required this.f1,
    required this.auc,
    this.cvRocAuc,
    this.isSelectedBest = false,
  });

  final String name;
  final double recall;
  final double precision;
  final double f1;
  final double auc;
  final double? cvRocAuc;
  final bool isSelectedBest;

  @override
  List<Object?> get props => [
        name,
        recall,
        precision,
        f1,
        auc,
        cvRocAuc,
        isSelectedBest,
      ];
}

class BiasGroupMetric extends Equatable {
  const BiasGroupMetric({
    required this.label,
    required this.recall,
    this.sampleCount = 0,
    this.smallPositiveSupport = false,
  });

  final String label;
  final double recall;
  final int sampleCount;
  final bool smallPositiveSupport;

  @override
  List<Object?> get props => [label, recall, sampleCount, smallPositiveSupport];
}

/// Repository contract for `/api/model-info`, `/api/model-comparison`, and
/// `/api/audit-report`.
abstract interface class InsightsRepository {
  Future<ModelInfoResponseDto> fetchModelInfo({bool forceRefresh = false});
  Future<ModelComparisonResponseDto> fetchModelComparison({
    bool forceRefresh = false,
  });
  Future<Uint8List> downloadAuditReportPdf();
  void clearCache();

  List<ModelMetricCardData> mapPerformanceMetrics(ModelInfoResponseDto info);
  List<GlobalShapFeature> mapGlobalShapFeatures(ModelInfoResponseDto info);
  List<ModelComparisonEntry> mapModelComparisons(
    ModelComparisonResponseDto comparison,
  );
  List<BiasGroupMetric> mapBiasGroups(SubgroupEvaluationDto evaluation);
}

/// Remote implementation backed by CardioLens Model Insights & Audit endpoints.
class RemoteInsightsRepository implements InsightsRepository {
  RemoteInsightsRepository({required this._apiClient});

  final ApiClient _apiClient;
  ModelInfoResponseDto? _cachedModelInfo;
  ModelComparisonResponseDto? _cachedComparison;

  @override
  Future<ModelInfoResponseDto> fetchModelInfo({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedModelInfo != null) {
      return _cachedModelInfo!;
    }
    final json = await _apiClient.getJson(ApiConfig.modelInfoPath);
    final dto = ModelInfoResponseDto.fromJson(json);
    _cachedModelInfo = dto;
    return dto;
  }

  @override
  Future<ModelComparisonResponseDto> fetchModelComparison({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedComparison != null) {
      return _cachedComparison!;
    }
    final json = await _apiClient.getJson(ApiConfig.modelComparisonPath);
    final dto = ModelComparisonResponseDto.fromJson(json);
    _cachedComparison = dto;
    return dto;
  }

  @override
  Future<Uint8List> downloadAuditReportPdf() async {
    final bytes = await _apiClient.postBytes(ApiConfig.auditReportPath);
    // Invalidate model info cache so next fetch reflects `audit_report.status == exported`.
    _cachedModelInfo = null;
    return bytes;
  }

  @override
  void clearCache() {
    _cachedModelInfo = null;
    _cachedComparison = null;
  }

  @override
  List<ModelMetricCardData> mapPerformanceMetrics(ModelInfoResponseDto info) {
    final m = info.testMetrics;
    final b = info.baseline.testMetrics;
    return <ModelMetricCardData>[
      ModelMetricCardData(
        title: 'Recall · priority',
        value: m.recall.toStringAsFixed(2),
        baselineText: 'Baseline ${b.recall.toStringAsFixed(2)}',
        isPriority: true,
      ),
      ModelMetricCardData(
        title: 'Precision',
        value: m.precision.toStringAsFixed(2),
        baselineText: 'Baseline ${b.precision.toStringAsFixed(2)}',
      ),
      ModelMetricCardData(
        title: 'F1-Score',
        value: m.f1.toStringAsFixed(2),
        baselineText: 'Baseline ${b.f1.toStringAsFixed(2)}',
      ),
      ModelMetricCardData(
        title: 'ROC-AUC',
        value: m.rocAuc.toStringAsFixed(2),
        baselineText: 'Baseline ${b.rocAuc.toStringAsFixed(2)}',
      ),
    ];
  }

  @override
  List<GlobalShapFeature> mapGlobalShapFeatures(ModelInfoResponseDto info) {
    final source =
        info.globalShap.top5.isNotEmpty ? info.globalShap.top5 : info.globalShap.features;
    if (source.isEmpty) return const <GlobalShapFeature>[];

    final maxVal = source
        .map((e) => e.meanAbsShap)
        .reduce((a, b) => a > b ? a : b);
    final safeMax = maxVal <= 0 ? 1.0 : maxVal;

    return source.map((entry) {
      return GlobalShapFeature(
        name: ClinicalFeatureMapper.humanizeFeatureName(entry.feature),
        importance: entry.meanAbsShap,
        normalizedWidth: (entry.meanAbsShap / safeMax).clamp(0.08, 1.0),
      );
    }).toList(growable: false);
  }

  @override
  List<ModelComparisonEntry> mapModelComparisons(
    ModelComparisonResponseDto comparison,
  ) {
    return comparison.models.map((entry) {
      return ModelComparisonEntry(
        name: entry.model,
        recall: entry.testMetrics.recall,
        precision: entry.testMetrics.precision,
        f1: entry.testMetrics.f1,
        auc: entry.testMetrics.rocAuc,
        cvRocAuc: entry.cvRocAuc,
        isSelectedBest: entry.selected,
      );
    }).toList(growable: false);
  }

  @override
  List<BiasGroupMetric> mapBiasGroups(SubgroupEvaluationDto evaluation) {
    return evaluation.groups.map((g) {
      return BiasGroupMetric(
        label: g.group,
        recall: g.recall ?? 0.0,
        sampleCount: g.sampleCount,
        smallPositiveSupport: g.smallPositiveSupport,
      );
    }).toList(growable: false);
  }
}
