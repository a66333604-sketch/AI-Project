import 'package:cardiolens/core/network/api_exceptions.dart';
import 'package:cardiolens/features/assessment/data/mappers/assessment_mapper.dart';
import 'package:cardiolens/features/assessment/data/models/assessment_dtos.dart';
import 'package:cardiolens/features/assessment/data/models/assessment_input.dart';
import 'package:cardiolens/features/assessment/data/models/assessment_result.dart';
import 'package:cardiolens/features/auth/data/auth_repository.dart';
import 'package:cardiolens/features/auth/data/models/login_response_model.dart';
import 'package:cardiolens/features/auth/data/models/user_model.dart';
import 'package:cardiolens/features/auth/view_model/auth_cubit.dart';
import 'package:cardiolens/features/auth/view_model/auth_state.dart';
import 'package:cardiolens/features/insights/data/models/model_insights_dtos.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAuthRepository implements AuthRepository {
  UserModel? sessionUser;
  ApiException? errorToThrow;

  @override
  Future<UserModel?> restoreSession() async => sessionUser;

  @override
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    final role =
        email.contains('auditor') ? UserRole.auditor : UserRole.clinician;
    sessionUser = UserModel(
      id: 1,
      name: role == UserRole.auditor ? 'Auditor Demo' : 'Doctor Demo',
      email: email,
      role: role,
    );
    return sessionUser!;
  }

  @override
  Future<void> signOut() async => sessionUser = null;
}

void main() {
  group('OpenAPI DTO Parsing', () {
    test('parses LoginResponseModel and maps DOCTOR/AUDITOR roles', () {
      final login = LoginResponseModel.fromJson(<String, dynamic>{
        'access_token': 'eyJhbGciOiJIUzI1NiJ9.payload.sig',
        'token_type': 'bearer',
        'user': {
          'id': 7,
          'name': 'Dr. Sara',
          'email': 'doctor@demo.com',
          'role': 'DOCTOR',
        },
      });

      expect(login.accessToken, 'eyJhbGciOiJIUzI1NiJ9.payload.sig');
      expect(login.user.role, UserRole.clinician);
      expect(login.user.name, 'Dr. Sara');
    });

    test('parses SavedPredictionResponseDto and maps to AssessmentResult', () {
      final dto = SavedPredictionResponseDto.fromJson(<String, dynamic>{
        'id': 42,
        'patient_id': '1042',
        'created_at': '2026-12-07T00:15:00Z',
        'prediction': 1,
        'probabilities': {'no_disease': 0.18, 'disease': 0.82},
        'risk_level': 'HIGH',
        'model': 'Logistic Regression',
        'model_sha256': 'abc123',
        'disclaimer': 'Synthetic demo prediction.',
        'explanation': {
          'method': 'independent_linear_shap_grouped',
          'units': 'log_odds',
          'base_log_odds': -0.1,
          'prediction_log_odds': 1.5,
          'contributions': [
            {'feature': 'oldpeak', 'shap_value': 0.42},
            {'feature': 'cp', 'shap_value': 0.35},
            {'feature': 'chol', 'shap_value': -0.12},
          ],
        },
      });

      final result = AssessmentMapper.fromSavedPrediction(
        dto,
        input: AssessmentInput.sampleHighRisk,
      );

      expect(result.id, 42);
      expect(result.patientId, 'Patient #1042');
      expect(result.riskLevel, RiskLevel.high);
      expect(result.probabilityPercent, 82);
      expect(result.shapFactors.first.featureName, 'ST depression');
      expect(result.shapFactors.first.impact, 0.42);
      expect(result.hasFullDetails, isTrue);
    });

    test('parses AuditorModelInfoResponse & ModelComparisonResponseDto', () {
      final modelInfo = ModelInfoResponseDto.fromJson(<String, dynamic>{
        'schema_version': '1.0',
        'generated_at': '2026-12-01T10:00:00Z',
        'model_name': 'Logistic Regression',
        'model_sha256': 'sha256-xyz',
        'selection_metric': 'training_cv_roc_auc',
        'dataset_name': 'Cleveland Heart',
        'dataset_size': 303,
        'training_samples': 242,
        'testing_samples': 61,
        'split_seed': 42,
        'input_features': ['age', 'sex'],
        'class_labels': {'0': 'No disease', '1': 'Disease'},
        'cv_roc_auc': 0.91,
        'test_metrics': {
          'accuracy': 0.88,
          'precision': 0.87,
          'recall': 0.92,
          'f1': 0.89,
          'roc_auc': 0.94,
          'false_negatives': 2,
          'false_positives': 4,
        },
        'baseline': {
          'model': 'Dummy',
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
            {'feature': 'cp', 'mean_abs_shap': 0.5},
          ],
          'top_5': [
            {'feature': 'cp', 'mean_abs_shap': 0.5},
          ],
        },
        'explanation_stability': {
          'status': 'passed',
          'method': 'iqr_perturbation',
          'top_k': 3,
          'perturbation_fraction_of_training_iqr': 0.05,
          'perturbed_features': ['age'],
          'test_samples': 61,
          'samples_with_valid_trials': 61,
          'trials': 100,
          'unchanged_trials': 95,
          'stability_rate': 0.95,
          'acceptance_status': 'accepted',
        },
        'bias_check': {
          'metric': 'recall',
          'sex': {
            'groups': [
              {
                'group': 'Male',
                'sample_count': 40,
                'positive_count': 20,
                'true_positives': 19,
                'recall': 0.95,
                'recall_ci95': [0.8, 0.99],
                'small_positive_support': false,
              },
            ],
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
          'limitation': 'Demo dataset size.',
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
        'limitations': ['Demo only'],
        'audit_report': {
          'status': 'exported',
          'last_exported_at': '2026-12-06T12:00:00Z',
        },
      });

      expect(modelInfo.modelName, 'Logistic Regression');
      expect(modelInfo.explanationStability.stabilityPercent, 95);
      expect(modelInfo.auditReport?.isExported, isTrue);

      final comparison = ModelComparisonResponseDto.fromJson(<String, dynamic>{
        'selected_model': 'Logistic Regression',
        'selection_metric': 'training_cv_roc_auc',
        'comparison_sort': 'test_recall_desc',
        'models': [
          {
            'model': 'Logistic Regression',
            'selected': true,
            'cv_roc_auc': 0.91,
            'test_metrics': {
              'accuracy': 0.88,
              'precision': 0.87,
              'recall': 0.92,
              'f1': 0.89,
              'roc_auc': 0.94,
              'false_negatives': 2,
              'false_positives': 4,
            },
          },
        ],
      });
      expect(comparison.models, hasLength(1));
      expect(comparison.models.first.selected, isTrue);
    });
  });

  group('AuthCubit', () {
    test('signIn, restoreSession, and handleUnauthorized update state cleanly',
        () async {
      var cacheCleared = false;
      final repo = _StubAuthRepository();
      final cubit = AuthCubit(
        authRepository: repo,
        onSessionCleared: () => cacheCleared = true,
      );

      final role = await cubit.signIn(
        email: 'doctor@demo.com',
        password: 'Doctor123!',
      );
      expect(role, UserRole.clinician);
      expect(cubit.state.isAuthenticated, isTrue);
      expect(cubit.state.name, 'Doctor Demo');

      cubit.handleUnauthorized();
      expect(cubit.state.isAuthenticated, isFalse);
      expect(cacheCleared, isTrue);
      expect(cubit.state.errorMessage, isNotNull);

      await cubit.close();
    });

    test('signIn surfaces ApiException message on failure', () async {
      final repo = _StubAuthRepository()
        ..errorToThrow = const UnauthorizedException(
          message: 'Invalid email or password',
        );
      final cubit = AuthCubit(authRepository: repo);

      final role = await cubit.signIn(
        email: 'doctor@demo.com',
        password: 'wrong',
      );
      expect(role, isNull);
      expect(cubit.state.status, AuthStatus.failure);
      expect(cubit.state.errorMessage, 'Invalid email or password');

      await cubit.close();
    });
  });
}
