import 'package:equatable/equatable.dart';

import '../../assessment/data/models/assessment_result.dart';

class DashboardState extends Equatable {
  const DashboardState({
    this.recentCases = const <AssessmentResult>[],
    this.totalAssessments = 0,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<AssessmentResult> recentCases;
  final int totalAssessments;
  final bool isLoading;
  final String? errorMessage;

  DashboardState copyWith({
    List<AssessmentResult>? recentCases,
    int? totalAssessments,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DashboardState(
      recentCases: recentCases ?? this.recentCases,
      totalAssessments: totalAssessments ?? this.totalAssessments,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        recentCases,
        totalAssessments,
        isLoading,
        errorMessage,
      ];
}
