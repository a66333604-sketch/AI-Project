import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/app_back_header.dart';
import '../../../core/utils/date_formatter.dart';
import '../view_model/auditor_cubit.dart';
import '../view_model/auditor_state.dart';

class AuditReportView extends StatefulWidget {
  const AuditReportView({super.key});

  @override
  State<AuditReportView> createState() => _AuditReportViewState();
}

class _AuditReportViewState extends State<AuditReportView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final cubit = context.read<AuditorCubit>();
        if (cubit.state.modelInfo == null) {
          cubit.loadAuditorData();
        }
      }
    });
  }

  List<(String, String)> _buildSections(AuditorState state) {
    final info = state.modelInfo;
    if (info == null) {
      return const <(String, String)>[
        ('Model Performance', 'Loading latest evaluation...'),
        ('Model Comparison', '7 models, sorted by Recall'),
        ('Global Feature Importance', 'Top 5 factors by SHAP'),
        ('Explanation Stability', 'Perturbation stability check'),
        ('Bias Check', 'Subgroup recall by sex and age'),
      ];
    }
    return <(String, String)>[
      (
        'Model Performance',
        'Recall ${info.testMetrics.recall.toStringAsFixed(2)} vs '
            'Baseline ${info.baseline.testMetrics.recall.toStringAsFixed(2)}',
      ),
      (
        'Model Comparison',
        '${state.models.length} models, sorted by Recall',
      ),
      ('Global Feature Importance', 'Top 5 factors by SHAP'),
      (
        'Explanation Stability',
        '${info.explanationStability.stabilityPercent}% of tests unchanged',
      ),
      (
        'Bias Check',
        '${info.reviewChecklist.biasByAgeAndSex.displayStatus} by sex and age',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: BlocConsumer<AuditorCubit, AuditorState>(
              listenWhen: (p, c) =>
                  p.exportStatus != c.exportStatus &&
                  c.exportStatus == AuditExportStatus.failed,
              listener: (context, state) {
                if (state.errorMessage == null) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.errorMessage!),
                    action: state.isPermissionPermanent
                        ? SnackBarAction(
                            label: 'Settings',
                            textColor: AppColors.primaryLight,
                            onPressed: () => context
                                .read<AuditorCubit>()
                                .openPermissionSettings(),
                          )
                        : null,
                  ),
                );
              },
              builder: (context, state) {
                final isExporting =
                    state.exportStatus == AuditExportStatus.exporting;
                final isExported =
                    state.exportStatus == AuditExportStatus.exported &&
                        state.exportedPdf != null;

                final info = state.modelInfo;
                final sections = _buildSections(state);
                final generatedDate = info != null && info.generatedAt.isNotEmpty
                    ? DateFormatter.formatShortDate(
                        DateFormatter.parseIso(info.generatedAt),
                      )
                    : DateFormatter.formatShortDate(DateTime.now());
                final modelLabel = info?.modelName ?? 'Logistic Regression';

                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppBackHeader(
                              title: 'Audit Report',
                              subtitle: 'Preview Before Export',
                              onBack: () => context.pop(),
                            ),
                            const SizedBox(height: 18),

                            // Audit Preview Card
                            AnimatedEntrance(
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Model Audit report',
                                      style: AppTextStyles.cardTitle.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'CardioLens · $modelLabel · $generatedDate',
                                      style: AppTextStyles.caption,
                                    ),
                                    const Divider(
                                      height: 24,
                                      color: AppColors.border,
                                    ),
                                    for (int i = 0;
                                        i < sections.length;
                                        i++) ...[
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Padding(
                                            padding: EdgeInsets.only(top: 2),
                                            child: Icon(
                                              Icons.check_circle_rounded,
                                              size: 18,
                                              color: AppColors.riskLow,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  sections[i].$1,
                                                  style: AppTextStyles
                                                      .fieldLabel
                                                      .copyWith(fontSize: 14.5),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  sections[i].$2,
                                                  style: AppTextStyles.caption,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (i != sections.length - 1)
                                        const Divider(
                                          height: 22,
                                          color: AppColors.border,
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            AnimatedEntrance(
                              delay: const Duration(milliseconds: 100),
                              child: Text(
                                'Format : PDF . No patient records are included',
                                style: AppTextStyles.bodySecondary.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w300,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Saved Audit PDF Banner with Share
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: isExported
                          ? Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                              child: Semantics(
                                liveRegion: true,
                                container: true,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.toastBackground,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.primaryLight,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Audit Report Saved',
                                              style: AppTextStyles.bodySecondary
                                                  .copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            Text(
                                              state.exportedPdf!.fileName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyles.caption
                                                  .copyWith(
                                                color: Colors.white
                                                    .withValues(alpha: 0.85),
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => context
                                            .read<AuditorCubit>()
                                            .shareAuditPdf(),
                                        style: TextButton.styleFrom(
                                          foregroundColor:
                                              AppColors.primaryLight,
                                          minimumSize: const Size(56, 48),
                                        ),
                                        child: const Text(
                                          'Share',
                                          style: TextStyle(
                                            fontFamily:
                                                AppTextStyles.fontFamily,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    // Bottom Action Buttons: Cancel & Export PDF
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: OutlinedButton(
                                onPressed: () => context.pop(),
                                child: const Text('Cancel'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: isExporting
                                    ? null
                                    : () => context
                                        .read<AuditorCubit>()
                                        .exportAuditPdf(),
                                child: isExporting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Export PDF',
                                        style: TextStyle(
                                          fontFamily: AppTextStyles.fontFamily,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
