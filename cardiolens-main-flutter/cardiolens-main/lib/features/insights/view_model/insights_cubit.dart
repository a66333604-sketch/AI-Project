import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../data/insights_repository.dart';
import 'insights_state.dart';

class InsightsCubit extends Cubit<InsightsState> {
  InsightsCubit({required this._repository}) : super(const InsightsState());

  final InsightsRepository _repository;

  Future<void> loadModelInfo({bool forceRefresh = false}) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final info = await _repository.fetchModelInfo(forceRefresh: forceRefresh);
      if (isClosed) return;

      final biasStatus = info.reviewChecklist.biasByAgeAndSex.displayStatus;
      emit(
        state.copyWith(
          modelName: info.modelName,
          baselineModelName: info.baseline.model,
          metrics: _repository.mapPerformanceMetrics(info),
          globalShap: _repository.mapGlobalShapFeatures(info),
          stabilityPercent: info.explanationStability.stabilityPercent,
          biasSummary: biasStatus,
          modelInfo: info,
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
          errorMessage: 'Could not load model insights. Please try again.',
        ),
      );
    }
  }
}
