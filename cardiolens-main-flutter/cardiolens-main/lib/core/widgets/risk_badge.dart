import 'package:flutter/material.dart';

import '../../features/assessment/data/models/assessment_result.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class RiskBadge extends StatelessWidget {
  const RiskBadge({
    super.key,
    required this.level,
    required this.text,
    this.large = false,
  });

  final RiskLevel level;
  final String text;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (level) {
      RiskLevel.high => (AppColors.riskHighBg, AppColors.riskHighText),
      RiskLevel.moderate => (
          AppColors.riskModerateBg,
          AppColors.riskModerateText,
        ),
      RiskLevel.low => (AppColors.riskLowBg, AppColors.riskLow),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 14 : 11,
        vertical: large ? 6 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(large ? 30 : 12),
      ),
      child: Text(
        text,
        style: AppTextStyles.badge.copyWith(
          color: fg,
          fontSize: large ? 12 : 10.5,
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.text,
    this.passed = true,
  });

  final String text;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: passed ? AppColors.riskLowBg : AppColors.primaryUltraLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: AppTextStyles.badge.copyWith(
          color: passed ? AppColors.riskLow : AppColors.textMuted,
          fontSize: 10.5,
        ),
      ),
    );
  }
}
