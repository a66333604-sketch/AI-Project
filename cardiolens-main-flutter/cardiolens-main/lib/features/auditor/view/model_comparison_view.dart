import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/app_back_header.dart';
import '../view_model/auditor_cubit.dart';
import '../view_model/auditor_state.dart';

class ModelComparisonView extends StatefulWidget {
  const ModelComparisonView({super.key});

  @override
  State<ModelComparisonView> createState() => _ModelComparisonViewState();
}

class _ModelComparisonViewState extends State<ModelComparisonView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final cubit = context.read<AuditorCubit>();
        if (cubit.state.models.isEmpty) {
          cubit.loadModelComparison();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: BlocBuilder<AuditorCubit, AuditorState>(
              builder: (context, state) {
                final cubit = context.read<AuditorCubit>();
                if (state.isLoading && state.models.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                if (state.loadErrorMessage != null && state.models.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.loadErrorMessage!,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.subtitle,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () =>
                                cubit.loadModelComparison(forceRefresh: true),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppBackHeader(
                              title: 'Model Comparison',
                              subtitle: 'Sorted by Recall, the priority metric',
                              onBack: () => context.pop(),
                            ),
                            const SizedBox(height: 20),

                            // 7-Model Comparison Table Card
                            AnimatedEntrance(
                              child: Container(
                                padding:
                                    const EdgeInsets.fromLTRB(14, 16, 14, 12),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  children: [
                                    // Interactive Sortable Column Headers
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 4,
                                      ),
                                      child: Row(
                                        children: [
                                          const Expanded(
                                            flex: 3,
                                            child: Text(
                                              'Model',
                                              style: AppTextStyles.fieldLabel,
                                            ),
                                          ),
                                          _SortableHeader(
                                            label: 'Recall',
                                            active: state.sortColumn ==
                                                ComparisonSortColumn.recall,
                                            onTap: () => cubit.sortModelsBy(
                                              ComparisonSortColumn.recall,
                                            ),
                                          ),
                                          _SortableHeader(
                                            label: 'Prec',
                                            active: state.sortColumn ==
                                                ComparisonSortColumn.precision,
                                            onTap: () => cubit.sortModelsBy(
                                              ComparisonSortColumn.precision,
                                            ),
                                          ),
                                          _SortableHeader(
                                            label: 'F1',
                                            active: state.sortColumn ==
                                                ComparisonSortColumn.f1,
                                            onTap: () => cubit.sortModelsBy(
                                              ComparisonSortColumn.f1,
                                            ),
                                          ),
                                          _SortableHeader(
                                            label: 'Auc',
                                            active: state.sortColumn ==
                                                ComparisonSortColumn.auc,
                                            onTap: () => cubit.sortModelsBy(
                                              ComparisonSortColumn.auc,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),

                                    for (int i = 0;
                                        i < state.models.length;
                                        i++) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: state.models[i].isSelectedBest
                                              ? AppColors.primaryRowHighlight
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                state.models[i].name,
                                                style: AppTextStyles.caption
                                                    .copyWith(
                                                  fontSize: 12,
                                                  color: AppColors.textPrimary,
                                                  fontWeight: state.models[i]
                                                          .isSelectedBest
                                                      ? FontWeight.w600
                                                      : FontWeight.w400,
                                                ),
                                              ),
                                            ),
                                            _MetricCell(
                                              value: state.models[i].recall,
                                              highlight: state
                                                  .models[i].isSelectedBest,
                                            ),
                                            _MetricCell(
                                              value: state.models[i].precision,
                                              highlight: state
                                                  .models[i].isSelectedBest,
                                            ),
                                            _MetricCell(
                                              value: state.models[i].f1,
                                              highlight: state
                                                  .models[i].isSelectedBest,
                                            ),
                                            _MetricCell(
                                              value: state.models[i].auc,
                                              highlight: state
                                                  .models[i].isSelectedBest,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!state.models[i].isSelectedBest &&
                                          i != state.models.length - 1)
                                        const Divider(
                                          height: 1,
                                          color: AppColors.border,
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Green-dot Selection Explanation Card
                            AnimatedEntrance(
                              delay: const Duration(milliseconds: 120),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(top: 4),
                                      width: 14,
                                      height: 14,
                                      decoration: const BoxDecoration(
                                        color: AppColors.riskLow,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'XG Boost has the highest Recall, so it '
                                        'misses the fewest patients. It was '
                                        'selected as the best model.',
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Bottom Back to Insights CTA
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: () => context.pop(),
                          child: const Text(
                            'Back to Insights',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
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

class _SortableHeader extends StatelessWidget {
  const _SortableHeader({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.fieldLabel.copyWith(
              fontSize: 13,
              color: active ? AppColors.primary : AppColors.textPrimary,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.value,
    required this.highlight,
  });

  final double value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        value.toStringAsFixed(2),
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(
          fontSize: 12,
          color: AppColors.textPrimary,
          fontWeight: highlight ? FontWeight.w600 : FontWeight.w300,
        ),
      ),
    );
  }
}
