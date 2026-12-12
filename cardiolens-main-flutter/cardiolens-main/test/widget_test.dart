import 'dart:async';
import 'dart:typed_data';

import 'package:cardiolens/app/cardiolens_app.dart';
import 'package:cardiolens/core/isolates/compute_isolates.dart';
import 'package:cardiolens/features/assessment/data/assessment_repository.dart';
import 'package:cardiolens/features/assessment/data/models/assessment_input.dart';
import 'package:cardiolens/features/assessment/data/models/assessment_result.dart';
import 'package:cardiolens/features/auth/data/auth_repository.dart';
import 'package:cardiolens/features/auth/data/models/user_model.dart';
import 'package:cardiolens/features/auth/view_model/auth_state.dart';
import 'package:cardiolens/features/insights/data/insights_repository.dart';
import 'package:cardiolens/features/insights/data/models/model_insights_dtos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  UserModel? _current;

  @override
  Future<UserModel?> restoreSession() async => _current;

  @override
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    final isAuditor = email.toLowerCase().contains('auditor');
    _current = UserModel(
      id: isAuditor ? 2 : 1,
      name: isAuditor ? 'Auditor' : 'Doctor',
      email: email.trim(),
      role: isAuditor ? UserRole.auditor : UserRole.clinician,
    );
    return _current!;
  }

  @override
  Future<void> signOut() async => _current = null;
}

class _FakeAssessmentRepository implements AssessmentRepository {
  final _controller = StreamController<List<AssessmentResult>>.broadcast();

  @override
  Stream<List<AssessmentResult>> get casesStream => _controller.stream;

  @override
  int get cachedTotalCount => 0;

  @override
  List<AssessmentResult> getCachedCases() => const <AssessmentResult>[];

  @override
  Future<AssessmentResult> getAssessmentDetail(int id) async =>
      throw UnimplementedError();

  @override
  Future<AssessmentPageResult> listAssessments({
    String? patientId,
    RiskLevel? riskLevel,
    int limit = 20,
    int offset = 0,
  }) async {
    return const AssessmentPageResult(
      items: <AssessmentResult>[],
      total: 0,
      limit: 20,
      offset: 0,
    );
  }

  @override
  Future<AssessmentResult> predict(AssessmentInput input) async =>
      throw UnimplementedError();

  @override
  void clearCache() {}

  @override
  void dispose() => _controller.close();
}

class _FakeInsightsRepository implements InsightsRepository {
  static final _info = ModelInfoResponseDto.fromJson(<String, dynamic>{
    'schema_version': '1.0',
    'generated_at': '2026-12-01T00:00:00Z',
    'model_name': 'Logistic Regression',
    'model_sha256': 'sha',
    'selection_metric': 'training_cv_roc_auc',
    'dataset_name': 'Cleveland',
    'dataset_size': 303,
    'training_samples': 242,
    'testing_samples': 61,
    'split_seed': 42,
    'input_features': ['age'],
    'class_labels': {'0': 'No', '1': 'Yes'},
    'cv_roc_auc': 0.91,
    'test_metrics': {
      'accuracy': 0.88,
      'precision': 0.87,
      'recall': 0.94,
      'f1': 0.90,
      'roc_auc': 0.95,
      'false_negatives': 2,
      'false_positives': 3,
    },
    'baseline': {
      'model': 'Baseline',
      'test_metrics': {
        'accuracy': 0.55,
        'precision': 0.55,
        'recall': 0.78,
        'f1': 0.64,
        'roc_auc': 0.50,
        'false_negatives': 8,
        'false_positives': 12,
      },
    },
    'global_shap': {
      'method': 'linear',
      'units': 'log_odds',
      'reference': 'training_set_transformed_mean',
      'evaluation_samples': 61,
      'features': [
        {'feature': 'cp', 'mean_abs_shap': 0.4},
      ],
      'top_5': [
        {'feature': 'cp', 'mean_abs_shap': 0.4},
      ],
    },
    'explanation_stability': {
      'status': 'passed',
      'method': 'iqr',
      'top_k': 3,
      'perturbation_fraction_of_training_iqr': 0.05,
      'perturbed_features': ['age'],
      'test_samples': 61,
      'samples_with_valid_trials': 61,
      'trials': 100,
      'unchanged_trials': 94,
      'stability_rate': 0.94,
      'acceptance_status': 'accepted',
    },
    'bias_check': {
      'metric': 'recall',
      'sex': {
        'groups': [],
        'recall_gap': 0.03,
        'status': 'within_limit',
        'small_support_warning': false,
      },
      'age': {
        'groups': [],
        'recall_gap': 0.04,
        'status': 'within_limit',
        'small_support_warning': false,
      },
      'age_cutoff': 55,
      'small_positive_support_threshold': 10,
      'max_recall_gap': 0.04,
      'acceptance_status': 'within_limit',
      'limitation': 'Demo',
    },
    'review_checklist': {
      'performance_vs_baseline': {
        'status': 'passed',
        'acceptance_status': 'accepted',
        'metric': 'recall',
      },
      'explanation_stability': {
        'status': 'passed',
        'acceptance_status': 'accepted',
      },
      'bias_by_age_and_sex': {
        'status': 'passed',
        'acceptance_status': 'accepted',
      },
    },
    'limitations': ['Demo'],
    'audit_report': {'status': 'not_exported', 'last_exported_at': null},
  });

  @override
  void clearCache() {}

  @override
  Future<Uint8List> downloadAuditReportPdf() async => Uint8List.fromList([1, 2]);

  @override
  Future<ModelComparisonResponseDto> fetchModelComparison({
    bool forceRefresh = false,
  }) async {
    return const ModelComparisonResponseDto(
      selectedModel: 'Logistic Regression',
      selectionMetric: 'training_cv_roc_auc',
      comparisonSort: 'test_recall_desc',
      models: <ModelComparisonEntryDto>[],
    );
  }

  @override
  Future<ModelInfoResponseDto> fetchModelInfo({
    bool forceRefresh = false,
  }) async =>
      _info;

  @override
  List<BiasGroupMetric> mapBiasGroups(SubgroupEvaluationDto evaluation) =>
      const <BiasGroupMetric>[];

  @override
  List<GlobalShapFeature> mapGlobalShapFeatures(ModelInfoResponseDto info) =>
      const <GlobalShapFeature>[];

  @override
  List<ModelComparisonEntry> mapModelComparisons(
    ModelComparisonResponseDto comparison,
  ) =>
      const <ModelComparisonEntry>[];

  @override
  List<ModelMetricCardData> mapPerformanceMetrics(ModelInfoResponseDto info) =>
      const <ModelMetricCardData>[];
}

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  test('Background Isolate computes heart risk, SHAP factors, and stability',
      () async {
    final output = await runHeartRiskAnalysisInIsolate(
      AssessmentInput.sampleHighRisk,
    );

    expect(output.probability, inInclusiveRange(0.06, 0.96));
    expect(output.shapFactors, hasLength(5));
    expect(output.stabilityPercent, inInclusiveRange(88, 99));
    expect(output.perturbationRuns, 100);
  });

  test('AssessmentInput validates all 13 clinical parameters', () {
    const empty = AssessmentInput();
    final errors = empty.validate();
    expect(errors.length, 13);

    final validErrors = AssessmentInput.sampleHighRisk.validate();
    expect(validErrors, isEmpty);
  });

  testWidgets(
    'Onboarding renders and navigates cleanly to Login and Clinician Dashboard',
    (WidgetTester tester) async {
      _setPhoneViewport(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        CardioLensApp(
          authRepositoryOverride: _FakeAuthRepository(),
          assessmentRepositoryOverride: _FakeAssessmentRepository(),
          insightsRepositoryOverride: _FakeInsightsRepository(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.textContaining('AI-Powered insights'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Welcome Back !'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField).at(0),
        'doctor@demo.com',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'Doctor123!',
      );
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Good Morning, Doctor'), findsOneWidget);
      expect(find.text('New Assessment'), findsOneWidget);

      handle.dispose();
    },
  );

  testWidgets('Auditor login routes directly to Auditor Dashboard',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);
    await tester.pumpWidget(
      CardioLensApp(
        authRepositoryOverride: _FakeAuthRepository(),
        assessmentRepositoryOverride: _FakeAssessmentRepository(),
        insightsRepositoryOverride: _FakeInsightsRepository(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.enterText(
      find.byType(TextField).at(0),
      'auditor@demo.com',
    );
    await tester.enterText(
      find.byType(TextField).at(1),
      'Auditor123!',
    );
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Auditor dashboard'), findsOneWidget);
    expect(
      find.text('Patient records are not shown for auditors'),
      findsOneWidget,
    );
  });
}
