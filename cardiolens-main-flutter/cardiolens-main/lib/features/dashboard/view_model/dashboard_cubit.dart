import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../../assessment/data/assessment_repository.dart';
import '../../assessment/data/models/assessment_result.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit({required AssessmentRepository repository})
      : _repository = repository,
        super(
          DashboardState(
            recentCases: List<AssessmentResult>.unmodifiable(
              repository.getCachedCases().take(3),
            ),
            totalAssessments: repository.cachedTotalCount,
          ),
        ) {
    _subscription = _repository.casesStream.listen(_onCasesChanged);
  }

  final AssessmentRepository _repository;
  StreamSubscription<List<AssessmentResult>>? _subscription;

  Future<void> loadRecentCases() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final page = await _repository.listAssessments(limit: 3, offset: 0);
      if (isClosed) return;
      emit(
        state.copyWith(
          recentCases: page.items,
          totalAssessments: page.total,
          isLoading: false,
          clearError: true,
        ),
      );
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, errorMessage: e.message));
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Could not load recent assessments.',
        ),
      );
    }
  }

  void _onCasesChanged(List<AssessmentResult> allCases) {
    if (isClosed) return;
    emit(
      state.copyWith(
        recentCases: List<AssessmentResult>.unmodifiable(allCases.take(3)),
        totalAssessments: _repository.cachedTotalCount > 0
            ? _repository.cachedTotalCount
            : allCases.length,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
