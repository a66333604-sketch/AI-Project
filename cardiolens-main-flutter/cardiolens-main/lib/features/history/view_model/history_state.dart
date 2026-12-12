import 'package:equatable/equatable.dart';

import '../../assessment/data/models/assessment_result.dart';

enum HistoryRiskFilter {
  all,
  high,
  moderate,
  low;

  String get label => switch (this) {
        HistoryRiskFilter.all => 'All',
        HistoryRiskFilter.high => 'High',
        HistoryRiskFilter.moderate => 'Moderate',
        HistoryRiskFilter.low => 'Low',
      };

  RiskLevel? get apiRiskLevel => switch (this) {
        HistoryRiskFilter.all => null,
        HistoryRiskFilter.high => RiskLevel.high,
        HistoryRiskFilter.moderate => RiskLevel.moderate,
        HistoryRiskFilter.low => RiskLevel.low,
      };
}

class HistoryState extends Equatable {
  const HistoryState({
    this.allCases = const <AssessmentResult>[],
    this.filteredCases = const <AssessmentResult>[],
    this.query = '',
    this.filter = HistoryRiskFilter.all,
    this.totalCount = 0,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  final List<AssessmentResult> allCases;
  final List<AssessmentResult> filteredCases;
  final String query;
  final HistoryRiskFilter filter;
  final int totalCount;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;

  HistoryState copyWith({
    List<AssessmentResult>? allCases,
    List<AssessmentResult>? filteredCases,
    String? query,
    HistoryRiskFilter? filter,
    int? totalCount,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HistoryState(
      allCases: allCases ?? this.allCases,
      filteredCases: filteredCases ?? this.filteredCases,
      query: query ?? this.query,
      filter: filter ?? this.filter,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        allCases,
        filteredCases,
        query,
        filter,
        totalCount,
        hasMore,
        isLoading,
        isLoadingMore,
        errorMessage,
      ];
}
