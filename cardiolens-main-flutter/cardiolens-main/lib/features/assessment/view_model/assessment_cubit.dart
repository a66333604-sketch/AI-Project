import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/pdf/pdf_export_service.dart';
import '../../../core/permissions/permission_service.dart';
import '../../../core/utils/clinical_feature_mapper.dart';
import '../data/assessment_repository.dart';
import '../data/models/assessment_input.dart';
import '../data/models/assessment_result.dart';
import 'assessment_state.dart';

class AssessmentCubit extends Cubit<AssessmentState> {
  AssessmentCubit({
    required this._repository,
    required this._pdfExportService,
    required this._permissionService,
  }) : super(const AssessmentState());

  final AssessmentRepository _repository;
  final PdfExportService _pdfExportService;
  final PermissionService _permissionService;

  int _activeRunToken = 0;

  void startNewForm() {
    _activeRunToken++;
    emit(
      AssessmentState(
        simulateNextError: state.simulateNextError,
      ),
    );
  }

  void fillSampleValues() {
    emit(
      state.copyWith(
        input: AssessmentInput.sampleHighRisk,
        fieldErrors: const <String, String>{},
        showValidationErrors: false,
      ),
    );
  }

  void updateInput(AssessmentInput updated, {String? clearedFieldKey}) {
    Map<String, String> nextErrors = state.fieldErrors;
    if (clearedFieldKey != null && nextErrors.containsKey(clearedFieldKey)) {
      nextErrors = Map<String, String>.from(nextErrors)..remove(clearedFieldKey);
    }
    emit(
      state.copyWith(
        input: updated,
        fieldErrors: nextErrors,
      ),
    );
  }

  void setSimulateNextError(bool value) {
    emit(state.copyWith(simulateNextError: value));
  }

  /// Validates all 13 clinical inputs and submits `POST /api/predict`.
  bool validateAndStartAnalysis({bool forceError = false}) {
    final errors = state.input.validate();
    if (errors.isNotEmpty) {
      emit(
        state.copyWith(
          fieldErrors: errors,
          showValidationErrors: true,
          phase: AssessmentPhase.editing,
        ),
      );
      return false;
    }

    final shouldFail = forceError || state.simulateNextError;
    emit(
      state.copyWith(
        fieldErrors: const <String, String>{},
        showValidationErrors: false,
        phase: AssessmentPhase.analyzing,
        progress: 0.28,
        completedSteps: 1,
        clearAnalysisError: true,
        exportPhase: ExportPhase.idle,
        clearExportedFile: true,
        clearExportError: true,
        simulateNextError: false,
      ),
    );

    _executeRemotePrediction(shouldFail: shouldFail);
    return true;
  }

  Future<void> _executeRemotePrediction({required bool shouldFail}) async {
    final runToken = ++_activeRunToken;
    final snapshot = state.input;

    if (shouldFail) {
      await Future<void>.delayed(const Duration(milliseconds: 550));
      if (isClosed || runToken != _activeRunToken) return;
      emit(
        state.copyWith(
          phase: AssessmentPhase.error,
          progress: 0.56,
          completedSteps: 1,
          analysisErrorMessage:
              'Simulated analysis error. Your clinical inputs are preserved.',
        ),
      );
      return;
    }

    // Advance progress smoothly while the backend runs prediction & SHAP.
    emit(state.copyWith(progress: 0.56, completedSteps: 1));

    try {
      final result = await _repository.predict(snapshot);
      if (isClosed || runToken != _activeRunToken) return;

      emit(state.copyWith(progress: 0.88, completedSteps: 2));
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (isClosed || runToken != _activeRunToken) return;

      emit(
        state.copyWith(
          phase: AssessmentPhase.result,
          progress: 1.0,
          completedSteps: 3,
          result: result,
          clearAnalysisError: true,
          exportPhase: ExportPhase.idle,
          clearExportedFile: true,
          clearExportError: true,
        ),
      );
    } on ValidationApiException catch (e) {
      if (isClosed || runToken != _activeRunToken) return;
      final mappedErrors = <String, String>{
        for (final entry in e.fieldErrors.entries)
          ClinicalFeatureMapper.apiFieldToFormKey(entry.key): entry.value,
      };
      emit(
        state.copyWith(
          phase: AssessmentPhase.error,
          progress: 0.56,
          completedSteps: 1,
          fieldErrors: mappedErrors,
          showValidationErrors: mappedErrors.isNotEmpty,
          analysisErrorMessage: e.message,
        ),
      );
    } on ApiException catch (e) {
      if (isClosed || runToken != _activeRunToken) return;
      emit(
        state.copyWith(
          phase: AssessmentPhase.error,
          progress: 0.56,
          completedSteps: 1,
          analysisErrorMessage: e.message,
        ),
      );
    } catch (_) {
      if (isClosed || runToken != _activeRunToken) return;
      emit(
        state.copyWith(
          phase: AssessmentPhase.error,
          progress: 0.56,
          completedSteps: 1,
          analysisErrorMessage:
              'Could not complete the analysis. Check your connection and try again.',
        ),
      );
    }
  }

  void cancelAnalysis() {
    _activeRunToken++;
    emit(
      state.copyWith(
        phase: AssessmentPhase.editing,
        progress: 0.0,
        completedSteps: 0,
      ),
    );
  }

  void retryAnalysis() {
    validateAndStartAnalysis(forceError: false);
  }

  void backToFormPreservingInputs() {
    _activeRunToken++;
    emit(
      state.copyWith(
        phase: AssessmentPhase.editing,
        progress: 0.0,
        completedSteps: 0,
      ),
    );
  }

  void openExistingCase(AssessmentResult existing) {
    _activeRunToken++;
    emit(
      state.copyWith(
        input: existing.input,
        result: existing,
        phase: AssessmentPhase.result,
        fieldErrors: const <String, String>{},
        showValidationErrors: false,
        clearAnalysisError: true,
        exportPhase: ExportPhase.idle,
        clearExportedFile: true,
        clearExportError: true,
      ),
    );
  }

  Future<void> exportCurrentReportPdf() async {
    final current = state.result;
    if (current == null || state.exportPhase == ExportPhase.preparing) return;

    emit(
      state.copyWith(
        exportPhase: ExportPhase.preparing,
        clearExportError: true,
        isPermissionPermanent: false,
      ),
    );

    try {
      final results = await Future.wait([
        _pdfExportService.exportPatientReport(current),
        Future<void>.delayed(const Duration(milliseconds: 450)),
      ]);
      if (isClosed) return;

      final exported = results.first as ExportedPdfFile;
      emit(
        state.copyWith(
          exportPhase: ExportPhase.exported,
          exportedFile: exported,
        ),
      );
    } on PdfExportException catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          exportPhase: ExportPhase.failed,
          exportErrorMessage: e.message,
          isPermissionPermanent: e.isPermissionPermanent,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          exportPhase: ExportPhase.failed,
          exportErrorMessage: 'Could not export PDF report. Please try again.',
        ),
      );
    }
  }

  Future<void> shareExportedReport() async {
    final file = state.exportedFile;
    if (file == null) return;
    try {
      await _pdfExportService.sharePdf(file);
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          exportPhase: ExportPhase.failed,
          exportErrorMessage: 'Unable to open system share sheet.',
        ),
      );
    }
  }

  Future<void> openPermissionSettings() async {
    await _permissionService.openSettings();
  }

  void dismissExportBanner() {
    if (state.exportPhase == ExportPhase.exported ||
        state.exportPhase == ExportPhase.failed) {
      emit(
        state.copyWith(
          exportPhase: ExportPhase.idle,
          clearExportError: true,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _activeRunToken++;
    return super.close();
  }
}
