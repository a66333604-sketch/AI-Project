import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_back_header.dart';
import '../../../core/widgets/risk_badge.dart';
import '../view_model/history_cubit.dart';
import '../view_model/history_state.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HistoryCubit>().loadAssessments(reset: true);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: BlocBuilder<HistoryCubit, HistoryState>(
            builder: (context, state) {
              final cubit = context.read<HistoryCubit>();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppBackHeader(
                          title: 'History',
                          onBack: () => context.go('/clinician/home'),
                        ),
                        const SizedBox(height: 14),

                        // Search Patient Id Input
                        TextField(
                          controller: _searchController,
                          onChanged: cubit.updateQuery,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Search Patient Id',
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                            suffixIcon: state.query.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () {
                                      _searchController.clear();
                                      cubit.updateQuery('');
                                    },
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(9),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(9),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Risk Filter Chips (All / High / Moderate / Low)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final filter in HistoryRiskFilter.values) ...[
                                _RiskFilterChip(
                                  label: filter.label,
                                  selected: state.filter == filter,
                                  onTap: () => cubit.selectFilter(filter),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Lazy ListView.builder with pull-to-refresh & pagination
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () => cubit.loadAssessments(reset: true),
                      child: state.isLoading && state.filteredCases.isEmpty
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            )
                          : state.errorMessage != null &&
                                  state.filteredCases.isEmpty
                              ? ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.all(24),
                                  children: [
                                    const SizedBox(height: 48),
                                    const Icon(
                                      Icons.cloud_off_rounded,
                                      size: 42,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      state.errorMessage!,
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.subtitle,
                                    ),
                                    const SizedBox(height: 12),
                                    Center(
                                      child: ElevatedButton(
                                        onPressed: () =>
                                            cubit.loadAssessments(reset: true),
                                        child: const Text('Retry'),
                                      ),
                                    ),
                                  ],
                                )
                              : state.filteredCases.isEmpty
                                  ? ListView(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      padding: const EdgeInsets.all(24),
                                      children: [
                                        const SizedBox(height: 60),
                                        const Icon(
                                          Icons.search_off_rounded,
                                          size: 42,
                                          color: AppColors.textSecondary,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'No matching patient assessments',
                                          textAlign: TextAlign.center,
                                          style: AppTextStyles.subtitle,
                                        ),
                                      ],
                                    )
                                  : ListView.separated(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(
                                        20,
                                        6,
                                        20,
                                        24,
                                      ),
                                      itemCount: state.filteredCases.length +
                                          (state.hasMore ? 1 : 0),
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) {
                                        if (index >=
                                            state.filteredCases.length) {
                                          return Center(
                                            child: state.isLoadingMore
                                                ? const Padding(
                                                    padding:
                                                        EdgeInsets.all(12),
                                                    child:
                                                        CircularProgressIndicator(
                                                      color: AppColors.primary,
                                                    ),
                                                  )
                                                : TextButton(
                                                    onPressed: () =>
                                                        cubit.loadAssessments(
                                                      reset: false,
                                                    ),
                                                    child: const Text(
                                                      'Load more cases',
                                                    ),
                                                  ),
                                          );
                                        }
                                        final item = state.filteredCases[index];
                                        return MergeSemantics(
                                          child: Material(
                                            color: AppColors.surface,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                              side: const BorderSide(
                                                color: AppColors.border,
                                              ),
                                            ),
                                            child: InkWell(
                                              onTap: () => context.push(
                                                '/case-detail',
                                                extra: item,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 11,
                                                ),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            item.patientId,
                                                            style: AppTextStyles
                                                                .body
                                                                .copyWith(
                                                              fontSize: 13.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            height: 2,
                                                          ),
                                                          Text(
                                                            item.timestampLabel,
                                                            style: AppTextStyles
                                                                .caption
                                                                .copyWith(
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w300,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    RiskBadge(
                                                      level: item.riskLevel,
                                                      text: item.badgeText,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RiskFilterChip extends StatelessWidget {
  const _RiskFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: 'Filter by $label risk',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
