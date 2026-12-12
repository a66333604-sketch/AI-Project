import 'package:equatable/equatable.dart';

/// Immutable SHAP attribution entry for a single clinical feature.
/// Positive [impact] raises predicted risk; negative [impact] lowers risk.
class ShapFactor extends Equatable {
  const ShapFactor({
    required this.featureName,
    required this.displayValue,
    required this.impact,
  });

  final String featureName;
  final String displayValue;
  final double impact;

  bool get raisesRisk => impact >= 0;

  String get formattedImpact {
    final absVal = impact.abs().toStringAsFixed(2);
    return impact >= 0 ? '+ $absVal' : '- $absVal';
  }

  @override
  List<Object?> get props => [featureName, displayValue, impact];
}
