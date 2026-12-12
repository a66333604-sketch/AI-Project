import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/pdf/pdf_export_service.dart';
import '../../../core/permissions/permission_service.dart';
import '../../insights/data/insights_repository.dart';
import 'auditor_state.dart';

class AuditorCubit extends Cubit<AuditorState> {
  AuditorCubit({
    required this._insightsRepository,
    required this._pdfExportService,
    required this._permissionService,
  }) : super(const AuditorState());

  final InsightsRepository _insightsRepository;
  final PdfExportService _pdfExportService;
  final PermissionService _permissionService;

  /// Loads `/api/model-info` (with Auditor `audit_report` status & bias check)
  /// and `/api/model-comparison` concurrently.
  Future<void> loadAuditorData({bool forceRefresh = false}) async {
    emit(state.copyWith(isLoading: true, clearLoadError: true));

    try {
      final infoFuture = _insightsRepository.fetchModelInfo(
        forceRefresh: forceRefresh,
      );
      final comparisonFuture = _insightsRepository.fetchModelComparison(
        forceRefresh: forceRefresh,
      );
      final info = await infoFuture;
      final comparison = await comparisonFuture;
      if (isClosed) return;

      final serverExported = info.auditReport?.isExported ?? false;
      final nextExportStatus = state.exportStatus == AuditExportStatus.exporting
          ? AuditExportStatus.exporting
          : (serverExported || state.exportedPdf != null
              ? AuditExportStatus.exported
              : AuditExportStatus.notExported);

      emit(
        state.copyWith(
          modelInfo: info,
          models: _insightsRepository.mapModelComparisons(comparison),
          biasBySex: _insightsRepository.mapBiasGroups(info.biasCheck.sex),
          biasByAge: _insightsRepository.mapBiasGroups(info.biasCheck.age),
          exportStatus: nextExportStatus,
          isLoading: false,
          clearLoadError: true,
        ),
      );
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, loadErrorMessage: e.message));
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          loadErrorMessage: 'Could not load audit evaluation data.',
        ),
      );
    }
  }

  Future<void> loadModelComparison({bool forceRefresh = false}) async {
    emit(state.copyWith(isLoading: true, clearLoadError: true));
    try {
      final comparison = await _insightsRepository.fetchModelComparison(
        forceRefresh: forceRefresh,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          models: _insightsRepository.mapModelComparisons(comparison),
          isLoading: false,
          clearLoadError: true,
        ),
      );
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, loadErrorMessage: e.message));
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          loadErrorMessage: 'Could not load model comparison data.',
        ),
      );
    }
  }

  void sortModelsBy(ComparisonSortColumn column) {
    final sorted = List<ModelComparisonEntry>.from(state.models)
      ..sort((a, b) {
        final av = switch (column) {
          ComparisonSortColumn.recall => a.recall,
          ComparisonSortColumn.precision => a.precision,
          ComparisonSortColumn.f1 => a.f1,
          ComparisonSortColumn.auc => a.auc,
        };
        final bv = switch (column) {
          ComparisonSortColumn.recall => b.recall,
          ComparisonSortColumn.precision => b.precision,
          ComparisonSortColumn.f1 => b.f1,
          ComparisonSortColumn.auc => b.auc,
        };
        return bv.compareTo(av);
      });

    emit(state.copyWith(models: sorted, sortColumn: column));
  }

  /// Downloads the official aggregate audit PDF from `POST /api/audit-report`,
  /// persists it locally via [PdfExportService], and refreshes server status.
  Future<bool> exportAuditPdf() async {
    if (state.exportStatus == AuditExportStatus.exporting) return false;

    emit(
      state.copyWith(
        exportStatus: AuditExportStatus.exporting,
        clearError: true,
        isPermissionPermanent: false,
      ),
    );

    try {
      final pdfBytes = await _insightsRepository.downloadAuditReportPdf();
      final file = await _pdfExportService.saveAuditReportBytes(pdfBytes);
      if (isClosed) return false;

      emit(
        state.copyWith(
          exportStatus: AuditExportStatus.exported,
          exportedPdf: file,
        ),
      );

      // Refresh `/api/model-info` in background so `last_exported_at` updates.
      _insightsRepository.fetchModelInfo(forceRefresh: true).then((updated) {
        if (!isClosed) {
          emit(state.copyWith(modelInfo: updated));
        }
      }).catchError((_) {});

      return true;
    } on ApiException catch (e) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          exportStatus: AuditExportStatus.failed,
          errorMessage: e.message,
        ),
      );
      return false;
    } on PdfExportException catch (e) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          exportStatus: AuditExportStatus.failed,
          errorMessage: e.message,
          isPermissionPermanent: e.isPermissionPermanent,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          exportStatus: AuditExportStatus.failed,
          errorMessage: 'Failed to download audit PDF report.',
        ),
      );
      return false;
    }
  }

  Future<void> shareAuditPdf() async {
    final file = state.exportedPdf;
    if (file == null) return;
    await _pdfExportService.sharePdf(file);
  }

  Future<void> openPermissionSettings() => _permissionService.openSettings();
}
