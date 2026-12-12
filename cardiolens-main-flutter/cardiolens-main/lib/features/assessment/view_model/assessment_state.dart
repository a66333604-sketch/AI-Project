import 'package:equatable/equatable.dart';

import '../../../core/pdf/pdf_export_service.dart';
import '../data/models/assessment_input.dart';
import '../data/models/assessment_result.dart';

enum AssessmentPhase {
  editing,
  analyzing,
  error,
  result,
}

enum ExportPhase {
  idle,
  preparing,
  exported,
  failed,
}

class AssessmentState extends Equatable {
  const AssessmentState({
    this.input = const AssessmentInput(),
    this.fieldErrors = const <String, String>{},
    this.showValidationErrors = false,
    this.phase = AssessmentPhase.editing,
    this.progress = 0.0,
    this.completedSteps = 0,
    this.result,
    this.analysisErrorMessage,
    this.exportPhase = ExportPhase.idle,
    this.exportedFile,
    this.exportErrorMessage,
    this.isPermissionPermanent = false,
    this.simulateNextError = false,
  });

  final AssessmentInput input;
  final Map<String, String> fieldErrors;
  final bool showValidationErrors;
  final AssessmentPhase phase;

  /// Loading progress 0.0 .. 1.0 during backend analysis.
  final double progress;

  /// 1 = Inputs Validated, 2 = Running the model, 3 = Calculating Explanations.
  final int completedSteps;

  final AssessmentResult? result;
  final String? analysisErrorMessage;
  final ExportPhase exportPhase;
  final ExportedPdfFile? exportedFile;
  final String? exportErrorMessage;
  final bool isPermissionPermanent;
  final bool simulateNextError;

  int get errorCount => fieldErrors.length;
  bool get hasErrors => showValidationErrors && fieldErrors.isNotEmpty;

  AssessmentState copyWith({
    AssessmentInput? input,
    Map<String, String>? fieldErrors,
    bool? showValidationErrors,
    AssessmentPhase? phase,
    double? progress,
    int? completedSteps,
    AssessmentResult? result,
    bool clearResult = false,
    String? analysisErrorMessage,
    bool clearAnalysisError = false,
    ExportPhase? exportPhase,
    ExportedPdfFile? exportedFile,
    bool clearExportedFile = false,
    String? exportErrorMessage,
    bool clearExportError = false,
    bool? isPermissionPermanent,
    bool? simulateNextError,
  }) {
    return AssessmentState(
      input: input ?? this.input,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      showValidationErrors: showValidationErrors ?? this.showValidationErrors,
      phase: phase ?? this.phase,
      progress: progress ?? this.progress,
      completedSteps: completedSteps ?? this.completedSteps,
      result: clearResult ? null : (result ?? this.result),
      analysisErrorMessage: clearAnalysisError
          ? null
          : (analysisErrorMessage ?? this.analysisErrorMessage),
      exportPhase: exportPhase ?? this.exportPhase,
      exportedFile:
          clearExportedFile ? null : (exportedFile ?? this.exportedFile),
      exportErrorMessage: clearExportError
          ? null
          : (exportErrorMessage ?? this.exportErrorMessage),
      isPermissionPermanent:
          isPermissionPermanent ?? this.isPermissionPermanent,
      simulateNextError: simulateNextError ?? this.simulateNextError,
    );
  }

  @override
  List<Object?> get props => [
        input,
        fieldErrors,
        showValidationErrors,
        phase,
        progress,
        completedSteps,
        result,
        analysisErrorMessage,
        exportPhase,
        exportedFile,
        exportErrorMessage,
        isPermissionPermanent,
        simulateNextError,
      ];
}
