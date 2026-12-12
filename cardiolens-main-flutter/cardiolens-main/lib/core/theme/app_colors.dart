import 'package:flutter/material.dart';

/// Exact design-system colors extracted from the CardioLens Figma file,
/// paired with high-contrast text tones to meet WCAG AA readability.
abstract final class AppColors {
  static const Color background = Color(0xFFF5F8FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color navBarSurface = Color(0xFFFFFEFE);

  // Brand teal palette
  static const Color primary = Color(0xFF0E7C86);
  static const Color primaryLight = Color(0xFF5FB8BF);
  static const Color primaryTint = Color(0xFFE3F4F5);
  static const Color primaryRowHighlight = Color(0x330E7C86); // 20%
  static const Color primarySubtleTint = Color(0x1F0E7C86); // 12%
  static const Color primaryUltraLight = Color(0x0D0E7C86); // 5%

  // Typography
  static const Color textPrimary = Color(0xFF0B1520);
  static const Color textSecondary = Color(0xFF5B6B7A);
  // Accessible muted grey (contrast >= 4.5:1 on white)
  static const Color textMuted = Color(0xFF64748B);
  static const Color textHint = Color(0xFF6B7B8A);

  // Borders & Dividers
  static const Color border = Color(0xFFE9E7E7);
  static const Color inputBorder = Color(0xFFE2E6EA);
  static const Color divider = Color(0xFFE0E0E0);
  static const Color trackEmpty = Color(0x125B6B7A);

  // Semantic Risk & Status Colors
  static const Color riskHigh = Color(0xFFE5484D);
  static const Color riskHighText = Color(0xFFC93B3B);
  static const Color riskHighBg = Color(0x38E5484D);
  static const Color riskHighBannerBg = Color(0x28E5484D);

  static const Color riskModerate = Color(0xFFF2A93B);
  static const Color riskModerateBg = Color(0x4DF2A93B);
  static const Color riskModerateText = Color(0xFF7A4E00);

  static const Color riskLow = Color(0xFF238560);
  static const Color riskLowBg = Color(0x38238560);
  static const Color riskLowSoftBg = Color(0x29238560);
  static const Color riskLowCardBg = Color(0x33238560);
  static const Color riskLowCardBorder = Color(0x85000023);

  // SHAP lowers risk
  static const Color shapLowersRisk = Color(0xFF2F6FB0);

  // Bias bar track
  static const Color biasTrackBg = Color(0x475FB8BF);

  // Export saved toast
  static const Color toastBackground = Color(0xEB0B2545);
}
