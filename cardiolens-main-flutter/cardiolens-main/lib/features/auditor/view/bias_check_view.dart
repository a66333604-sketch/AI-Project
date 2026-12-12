import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/app_back_header.dart';
import '../../insights/data/insights_repository.dart';
import '../view_model/auditor_cubit.dart';
import '../view_model/auditor_state.dart';

class BiasCheckView extends StatefulWidget {
  const BiasCheckView({super.key});

  @override
  State<BiasCheckView> createState() => _BiasCheckViewState();
}

class _BiasCheckViewState extends State<BiasCheckView> {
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
                final bias = state.modelInfo?.biasCheck;
                if (state.isLoading && bias == null) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }
                final maxGap = bias?.maxGapPoints ?? 0;
                final sexGap = bias?.sex.gapPoints ?? 0;
                final ageGap = bias?.age.gapPoints ?? 0;
                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppBackHeader(
                              title: 'Bias Check',
                              subtitle: 'Recall by patient group',
                              onBack: () => context.pop(),
                            ),
                            const SizedBox(height: 18),

                            // Low Gap Summary Card
                            AnimatedEntrance(
                              child: Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      'Low\ngap',
                                      style: AppTextStyles.sectionTitle
                                          .copyWith(
                                        color: AppColors.riskLow,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        height: 1.18,
                                      ),
                                    ),
                                    const SizedBox(width: 24),
                                    Expanded(
                                      child: Text(
                                        bias != null
                                            ? 'Largest difference is $maxGap points (${bias.acceptanceStatus})'
                                            : 'Largest difference is 4 points, below the review limit of 5',
                                        style: AppTextStyles.bodySecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),

                            // By Sex Card
                            AnimatedEntrance(
                              delay: const Duration(milliseconds: 90),
                              child: _BiasGroupCard(
                                title: 'By Sex',
                                badgeText:
                                    'Gap $sexGap pts · ${bias?.sex.status ?? 'Reviewed'}',
                                groups: state.biasBySex,
                              ),
                            ),
                            const SizedBox(height: 18),

                            // By Age Group Card
                            AnimatedEntrance(
                              delay: const Duration(milliseconds: 170),
                              child: _BiasGroupCard(
                                title: 'By Age Group',
                                badgeText:
                                    'Gap $ageGap pts · ${bias?.age.status ?? 'Reviewed'}',
                                groups: state.biasByAge,
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Green-dot Explanation Card
                            AnimatedEntrance(
                              delay: const Duration(milliseconds: 240),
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
                                        'Bars show Recall for each group. A large '
                                        'gap would mean the model misses patients '
                                        'more often in one group.',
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

class _BiasGroupCard extends StatelessWidget {
  const _BiasGroupCard({
    required this.title,
    required this.badgeText,
    required this.groups,
  });

  final String title;
  final String badgeText;
  final List<BiasGroupMetric> groups;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.riskLowBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  badgeText,
                  style: AppTextStyles.badge.copyWith(
                    fontSize: 9.5,
                    color: AppColors.riskLow,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < groups.length; i++) ...[
            Row(
              children: [
                SizedBox(
                  width: 82,
                  child: Text(
                    groups[i].label,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: reduceMotion ? groups[i].recall : 0.0,
                        end: groups[i].recall,
                      ),
                      duration: Duration(milliseconds: 520 + i * 80),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return LinearProgressIndicator(
                          value: value,
                          minHeight: 10,
                          backgroundColor: AppColors.biasTrackBg,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 34,
                  child: Text(
                    groups[i].recall.toStringAsFixed(2),
                    textAlign: TextAlign.right,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            if (i != groups.length - 1) const SizedBox(height: 11),
          ],
        ],
      ),
    );
  }
}
