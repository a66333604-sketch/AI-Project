import 'package:equatable/equatable.dart';

import '../data/insights_repository.dart';
import '../data/models/model_insights_dtos.dart';

class InsightsState extends Equatable {
  const InsightsState({
    this.modelName = 'Logistic Regression',
    this.baselineModelName = 'Baseline',
    this.metrics = const <ModelMetricCardData>[],
    this.globalShap = const <GlobalShapFeature>[],
    this.stabilityPercent = 0,
    this.biasSummary = 'Pending',
    this.modelInfo,
    this.isLoading = false,
    this.errorMessage,
  });

  final String modelName;
  final String baselineModelName;
  final List<ModelMetricCardData> metrics;
  final List<GlobalShapFeature> globalShap;
  final int stabilityPercent;
  final String biasSummary;
  final ModelInfoResponseDto? modelInfo;
  final bool isLoading;
  final String? errorMessage;

  InsightsState copyWith({
    String? modelName,
    String? baselineModelName,
    List<ModelMetricCardData>? metrics,
    List<GlobalShapFeature>? globalShap,
    int? stabilityPercent,
    String? biasSummary,
    ModelInfoResponseDto? modelInfo,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return InsightsState(
      modelName: modelName ?? this.modelName,
      baselineModelName: baselineModelName ?? this.baselineModelName,
      metrics: metrics ?? this.metrics,
      globalShap: globalShap ?? this.globalShap,
      stabilityPercent: stabilityPercent ?? this.stabilityPercent,
      biasSummary: biasSummary ?? this.biasSummary,
      modelInfo: modelInfo ?? this.modelInfo,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        modelName,
        baselineModelName,
        metrics,
        globalShap,
        stabilityPercent,
        biasSummary,
        modelInfo,
        isLoading,
        errorMessage,
      ];
}
