import 'package:equatable/equatable.dart';

import '../../../core/pdf/pdf_export_service.dart';
import '../../insights/data/insights_repository.dart';
import '../../insights/data/models/model_insights_dtos.dart';

enum AuditExportStatus {
  notExported,
  exporting,
  exported,
  failed,
}

enum ComparisonSortColumn {
  recall,
  precision,
  f1,
  auc,
}

class AuditorState extends Equatable {
  const AuditorState({
    this.models = const <ModelComparisonEntry>[],
    this.biasBySex = const <BiasGroupMetric>[],
    this.biasByAge = const <BiasGroupMetric>[],
    this.modelInfo,
    this.sortColumn = ComparisonSortColumn.recall,
    this.exportStatus = AuditExportStatus.notExported,
    this.exportedPdf,
    this.isLoading = false,
    this.loadErrorMessage,
    this.errorMessage,
    this.isPermissionPermanent = false,
  });

  final List<ModelComparisonEntry> models;
  final List<BiasGroupMetric> biasBySex;
  final List<BiasGroupMetric> biasByAge;
  final ModelInfoResponseDto? modelInfo;
  final ComparisonSortColumn sortColumn;
  final AuditExportStatus exportStatus;
  final ExportedPdfFile? exportedPdf;
  final bool isLoading;
  final String? loadErrorMessage;
  final String? errorMessage;
  final bool isPermissionPermanent;

  AuditorState copyWith({
    List<ModelComparisonEntry>? models,
    List<BiasGroupMetric>? biasBySex,
    List<BiasGroupMetric>? biasByAge,
    ModelInfoResponseDto? modelInfo,
    ComparisonSortColumn? sortColumn,
    AuditExportStatus? exportStatus,
    ExportedPdfFile? exportedPdf,
    bool? isLoading,
    String? loadErrorMessage,
    bool clearLoadError = false,
    String? errorMessage,
    bool clearError = false,
    bool? isPermissionPermanent,
  }) {
    return AuditorState(
      models: models ?? this.models,
      biasBySex: biasBySex ?? this.biasBySex,
      biasByAge: biasByAge ?? this.biasByAge,
      modelInfo: modelInfo ?? this.modelInfo,
      sortColumn: sortColumn ?? this.sortColumn,
      exportStatus: exportStatus ?? this.exportStatus,
      exportedPdf: exportedPdf ?? this.exportedPdf,
      isLoading: isLoading ?? this.isLoading,
      loadErrorMessage: clearLoadError
          ? null
          : (loadErrorMessage ?? this.loadErrorMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isPermissionPermanent:
          isPermissionPermanent ?? this.isPermissionPermanent,
    );
  }

  @override
  List<Object?> get props => [
        models,
        biasBySex,
        biasByAge,
        modelInfo,
        sortColumn,
        exportStatus,
        exportedPdf,
        isLoading,
        loadErrorMessage,
        errorMessage,
        isPermissionPermanent,
      ];
}
