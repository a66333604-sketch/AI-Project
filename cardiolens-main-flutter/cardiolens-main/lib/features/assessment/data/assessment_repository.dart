import 'dart:async';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/clinical_feature_mapper.dart';
import 'mappers/assessment_mapper.dart';
import 'models/assessment_dtos.dart';
import 'models/assessment_input.dart';
import 'models/assessment_result.dart';

class AssessmentPageResult {
  const AssessmentPageResult({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<AssessmentResult> items;
  final int total;
  final int limit;
  final int offset;

  bool get hasMore => offset + items.length < total;
}

/// Repository contract for clinical predictions and saved Doctor assessments.
abstract interface class AssessmentRepository {
  Stream<List<AssessmentResult>> get casesStream;
  int get cachedTotalCount;
  List<AssessmentResult> getCachedCases();

  Future<AssessmentResult> predict(AssessmentInput input);

  Future<AssessmentPageResult> listAssessments({
    String? patientId,
    RiskLevel? riskLevel,
    int limit = 20,
    int offset = 0,
  });

  Future<AssessmentResult> getAssessmentDetail(int id);

  void clearCache();
  void dispose();
}

/// Remote implementation backed by:
/// - `POST /api/predict`
/// - `GET /api/assessments`
/// - `GET /api/assessments/{id}`
class RemoteAssessmentRepository implements AssessmentRepository {
  RemoteAssessmentRepository({required this._apiClient});

  final ApiClient _apiClient;
  final List<AssessmentResult> _cachedCases = <AssessmentResult>[];
  final Map<int, AssessmentResult> _detailCache = <int, AssessmentResult>{};
  int _cachedTotalCount = 0;

  final StreamController<List<AssessmentResult>> _casesController =
      StreamController<List<AssessmentResult>>.broadcast();

  @override
  Stream<List<AssessmentResult>> get casesStream => _casesController.stream;

  @override
  int get cachedTotalCount => _cachedTotalCount;

  @override
  List<AssessmentResult> getCachedCases() =>
      List<AssessmentResult>.unmodifiable(_cachedCases);

  @override
  Future<AssessmentResult> predict(AssessmentInput input) async {
    final payload = ClinicalFeatureMapper.toPredictionRequestJson(input);
    final json = await _apiClient.postJson(
      ApiConfig.predictPath,
      data: payload,
    );

    final dto = SavedPredictionResponseDto.fromJson(json);
    final result = AssessmentMapper.fromSavedPrediction(dto, input: input);

    _cachedCases.removeWhere((item) => item.id == result.id);
    _cachedCases.insert(0, result);
    if (result.id != null) {
      _detailCache[result.id!] = result;
    }
    _cachedTotalCount = _cachedTotalCount + 1;
    _emitCases();

    return result;
  }

  @override
  Future<AssessmentPageResult> listAssessments({
    String? patientId,
    RiskLevel? riskLevel,
    int limit = 20,
    int offset = 0,
  }) async {
    final query = <String, dynamic>{
      'limit': limit.clamp(1, 100),
      'offset': offset < 0 ? 0 : offset,
    };
    if (patientId != null && patientId.isNotEmpty) {
      query['patient_id'] = patientId;
    }
    if (riskLevel != null) {
      query['risk_level'] = riskLevel.apiValue;
    }

    final json = await _apiClient.getJson(
      ApiConfig.assessmentsPath,
      queryParameters: query,
    );

    final pageDto = AssessmentPageDto.fromJson(json);
    final mappedItems = pageDto.items.map((summaryDto) {
      // Reuse full detail if we already loaded it in this session.
      final existingDetail = _detailCache[summaryDto.id];
      if (existingDetail != null) return existingDetail;
      return AssessmentMapper.fromSummary(summaryDto);
    }).toList(growable: false);

    // Update the primary unfiltered cache when fetching the default list.
    final isUnfiltered =
        (patientId == null || patientId.isEmpty) && riskLevel == null;
    if (isUnfiltered) {
      if (offset == 0) {
        _cachedCases
          ..clear()
          ..addAll(mappedItems);
      } else {
        for (final item in mappedItems) {
          if (!_cachedCases.any((c) => c.id == item.id)) {
            _cachedCases.add(item);
          }
        }
      }
      _cachedTotalCount = pageDto.total;
      _emitCases();
    }

    return AssessmentPageResult(
      items: mappedItems,
      total: pageDto.total,
      limit: pageDto.limit,
      offset: pageDto.offset,
    );
  }

  @override
  Future<AssessmentResult> getAssessmentDetail(int id) async {
    final cached = _detailCache[id];
    if (cached != null && cached.hasFullDetails) {
      return cached;
    }

    final json = await _apiClient.getJson(ApiConfig.assessmentDetailPath(id));
    final dto = AssessmentDetailDto.fromJson(json);
    final result = AssessmentMapper.fromDetail(dto);

    _detailCache[id] = result;
    final idx = _cachedCases.indexWhere((c) => c.id == id);
    if (idx != -1) {
      _cachedCases[idx] = result;
      _emitCases();
    }

    return result;
  }

  @override
  void clearCache() {
    _cachedCases.clear();
    _detailCache.clear();
    _cachedTotalCount = 0;
    _emitCases();
  }

  void _emitCases() {
    if (!_casesController.isClosed) {
      _casesController.add(getCachedCases());
    }
  }

  @override
  void dispose() {
    _casesController.close();
  }
}
