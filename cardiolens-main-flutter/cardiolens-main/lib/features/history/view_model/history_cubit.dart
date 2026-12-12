import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/utils/date_formatter.dart';
import '../../assessment/data/assessment_repository.dart';
import '../../assessment/data/models/assessment_result.dart';
import 'history_state.dart';

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit({required AssessmentRepository repository})
      : _repository = repository,
        super(
          HistoryState(
            allCases: repository.getCachedCases(),
            filteredCases: repository.getCachedCases(),
            totalCount: repository.cachedTotalCount,
          ),
        ) {
    _subscription = _repository.casesStream.listen(_onCasesUpdated);
  }

  static const int _pageSize = 20;

  final AssessmentRepository _repository;
  StreamSubscription<List<AssessmentResult>>? _subscription;
  Timer? _debounce;
  int _requestToken = 0;

  Future<void> loadAssessments({bool reset = true}) async {
    final token = ++_requestToken;
    final offset = reset ? 0 : state.filteredCases.length;

    if (reset) {
      emit(state.copyWith(isLoading: true, clearError: true));
    } else {
      if (state.isLoadingMore || !state.hasMore) return;
      emit(state.copyWith(isLoadingMore: true, clearError: true));
    }

    try {
      final digitsQuery = DateFormatter.extractDigitsOnly(state.query);
      final page = await _repository.listAssessments(
        patientId: digitsQuery,
        riskLevel: state.filter.apiRiskLevel,
        limit: _pageSize,
        offset: offset,
      );
      if (isClosed || token != _requestToken) return;

      final combined = reset
          ? page.items
          : <AssessmentResult>[...state.filteredCases, ...page.items];

      emit(
        state.copyWith(
          allCases: _repository.getCachedCases(),
          filteredCases: combined,
          totalCount: page.total,
          hasMore: combined.length < page.total,
          isLoading: false,
          isLoadingMore: false,
          clearError: true,
        ),
      );
    } on ApiException catch (e) {
      if (isClosed || token != _requestToken) return;
      emit(
        state.copyWith(
          isLoading: false,
          isLoadingMore: false,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      if (isClosed || token != _requestToken) return;
      emit(
        state.copyWith(
          isLoading: false,
          isLoadingMore: false,
          errorMessage: 'Could not load assessment history.',
        ),
      );
    }
  }

  void updateQuery(String query) {
    emit(state.copyWith(query: query));
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 320), () {
      if (!isClosed) {
        loadAssessments(reset: true);
      }
    });
  }

  void selectFilter(HistoryRiskFilter filter) {
    if (state.filter == filter) return;
    emit(state.copyWith(filter: filter));
    loadAssessments(reset: true);
  }

  void _onCasesUpdated(List<AssessmentResult> cases) {
    if (isClosed) return;
    // Reflect newly saved predictions immediately when viewing the unfiltered list.
    if (state.query.trim().isEmpty && state.filter == HistoryRiskFilter.all) {
      emit(
        state.copyWith(
          allCases: cases,
          filteredCases: cases,
          totalCount: _repository.cachedTotalCount > 0
              ? _repository.cachedTotalCount
              : cases.length,
        ),
      );
    } else {
      emit(state.copyWith(allCases: cases));
    }
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _subscription?.cancel();
    return super.close();
  }
}
