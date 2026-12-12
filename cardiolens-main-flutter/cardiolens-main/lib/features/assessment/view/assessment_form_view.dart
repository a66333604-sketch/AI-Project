import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/app_back_header.dart';
import '../data/models/assessment_input.dart';
import '../view_model/assessment_cubit.dart';
import '../view_model/assessment_state.dart';

class AssessmentFormView extends StatefulWidget {
  const AssessmentFormView({super.key});

  @override
  State<AssessmentFormView> createState() => _AssessmentFormViewState();
}

class _AssessmentFormViewState extends State<AssessmentFormView> {
  late final TextEditingController _ageCtrl;
  late final TextEditingController _bpCtrl;
  late final TextEditingController _cholCtrl;
  late final TextEditingController _hrCtrl;
  late final TextEditingController _stDepCtrl;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    final input = context.read<AssessmentCubit>().state.input;
    _ageCtrl = TextEditingController(text: input.ageText);
    _bpCtrl = TextEditingController(text: input.restingBpText);
    _cholCtrl = TextEditingController(text: input.cholesterolText);
    _hrCtrl = TextEditingController(text: input.maxHeartRateText);
    _stDepCtrl = TextEditingController(text: input.stDepressionText);
  }

  void _syncControllersFromInput(AssessmentInput input) {
    if (_ageCtrl.text != input.ageText) _ageCtrl.text = input.ageText;
    if (_bpCtrl.text != input.restingBpText) _bpCtrl.text = input.restingBpText;
    if (_cholCtrl.text != input.cholesterolText) {
      _cholCtrl.text = input.cholesterolText;
    }
    if (_hrCtrl.text != input.maxHeartRateText) {
      _hrCtrl.text = input.maxHeartRateText;
    }
    if (_stDepCtrl.text != input.stDepressionText) {
      _stDepCtrl.text = input.stDepressionText;
    }
  }

  @override
  void dispose() {
    _ageCtrl.dispose();
    _bpCtrl.dispose();
    _cholCtrl.dispose();
    _hrCtrl.dispose();
    _stDepCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _submit({bool forceError = false}) {
    FocusScope.of(context).unfocus();
    final valid = context
        .read<AssessmentCubit>()
        .validateAndStartAnalysis(forceError: forceError);
    if (valid) {
      context.push('/assessment/loading');
    } else if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: BlocConsumer<AssessmentCubit, AssessmentState>(
              listenWhen: (p, c) => p.input != c.input,
              listener: (context, state) {
                _syncControllersFromInput(state.input);
              },
              builder: (context, state) {
                final input = state.input;
                final errors = state.showValidationErrors
                    ? state.fieldErrors
                    : const <String, String>{};
                final cubit = context.read<AssessmentCubit>();

                return SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppBackHeader(
                        title: 'New Assessment',
                        subtitle: state.hasErrors
                            ? null
                            : "Enter patient's clinical parameters",
                        onBack: () => context.pop(),
                        trailing: Tooltip(
                          message: 'Fill sample patient values',
                          child: TextButton(
                            onPressed: cubit.fillSampleValues,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              minimumSize: const Size(48, 48),
                            ),
                            child: const Text(
                              'Sample',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Validation Errors Banner (exact Figma Form Validation Errors)
                      AnimatedSize(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        child: state.hasErrors
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  top: 8,
                                  bottom: 14,
                                ),
                                child: Semantics(
                                  liveRegion: true,
                                  container: true,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.riskHighBannerBg,
                                        borderRadius: BorderRadius.circular(7),
                                        border: Border.all(
                                          color: AppColors.riskHigh,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 16,
                                            height: 16,
                                            decoration: BoxDecoration(
                                              color: AppColors.riskHighBg,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.riskHigh,
                                              ),
                                            ),
                                            alignment: Alignment.center,
                                            child: const Text(
                                              '!',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.riskHigh,
                                                height: 1,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '${state.errorCount} '
                                            '${state.errorCount == 1 ? 'Field' : 'Fields'} needed',
                                            style:
                                                AppTextStyles.caption.copyWith(
                                              color: AppColors.riskHighText,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox(height: 18),
                      ),

                      // Row 1: Age (years) & Sex
                      AnimatedEntrance(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _NumberFormField(
                                label: 'Age (years)',
                                hint: 'e.g  54',
                                controller: _ageCtrl,
                                errorText: errors['age'],
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(3),
                                ],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(ageText: v),
                                  clearedFieldKey: 'age',
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _DropdownFormField(
                                label: 'Sex',
                                value: input.sex,
                                items: AssessmentInput.sexOptions,
                                errorText: errors['sex'],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(sex: v),
                                  clearedFieldKey: 'sex',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Row 2: Chest Pain Type (full width)
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 50),
                        child: _DropdownFormField(
                          label: 'Chest Pain Type',
                          value: input.chestPainType,
                          items: AssessmentInput.chestPainOptions,
                          errorText: errors['chestPainType'],
                          onChanged: (v) => cubit.updateInput(
                            input.copyWith(chestPainType: v),
                            clearedFieldKey: 'chestPainType',
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Row 3: Resting BP & Cholesterol
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 90),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _NumberFormField(
                                label: 'Resting BP (mm hg)',
                                hint: 'e.g  130',
                                controller: _bpCtrl,
                                errorText: errors['restingBp'],
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(3),
                                ],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(restingBpText: v),
                                  clearedFieldKey: 'restingBp',
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _NumberFormField(
                                label: 'Cholesterol (mg/dl)',
                                hint: 'e.g  220',
                                controller: _cholCtrl,
                                errorText: errors['cholesterol'],
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(3),
                                ],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(cholesterolText: v),
                                  clearedFieldKey: 'cholesterol',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Row 4: Fasting sugar > 120 & Resting ECG
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 130),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _DropdownFormField(
                                label: 'Fasting sugar > 120',
                                value: input.fastingSugarOver120,
                                items: AssessmentInput.yesNoOptions,
                                errorText: errors['fastingSugar'],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(fastingSugarOver120: v),
                                  clearedFieldKey: 'fastingSugar',
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _DropdownFormField(
                                label: 'Resting ECG',
                                value: input.restingEcg,
                                items: AssessmentInput.restingEcgOptions,
                                errorText: errors['restingEcg'],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(restingEcg: v),
                                  clearedFieldKey: 'restingEcg',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Row 5: Max Heart rate & Exercise angina
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 170),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _NumberFormField(
                                label: 'Max Heart rate',
                                hint: 'e.g  150',
                                controller: _hrCtrl,
                                errorText: errors['maxHeartRate'],
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(3),
                                ],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(maxHeartRateText: v),
                                  clearedFieldKey: 'maxHeartRate',
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _DropdownFormField(
                                label: 'Exercise angina',
                                value: input.exerciseAngina,
                                items: AssessmentInput.yesNoOptions,
                                errorText: errors['exerciseAngina'],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(exerciseAngina: v),
                                  clearedFieldKey: 'exerciseAngina',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Row 6: ST depression & ST slope
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 210),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _NumberFormField(
                                label: 'ST depression',
                                hint: 'e.g  1.5',
                                controller: _stDepCtrl,
                                errorText: errors['stDepression'],
                                decimal: true,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d{0,2}$'),
                                  ),
                                ],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(stDepressionText: v),
                                  clearedFieldKey: 'stDepression',
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _DropdownFormField(
                                label: 'ST slope',
                                value: input.stSlope,
                                items: AssessmentInput.stSlopeOptions,
                                errorText: errors['stSlope'],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(stSlope: v),
                                  clearedFieldKey: 'stSlope',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Row 7: Major vessels & Thalassemia
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 250),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _DropdownFormField(
                                label: 'Major vessels (0 to 3)',
                                value: input.majorVessels,
                                items: AssessmentInput.majorVesselsOptions,
                                errorText: errors['majorVessels'],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(majorVessels: v),
                                  clearedFieldKey: 'majorVessels',
                                ),
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _DropdownFormField(
                                label: 'Thalassemia',
                                value: input.thalassemia,
                                items: AssessmentInput.thalassemiaOptions,
                                errorText: errors['thalassemia'],
                                onChanged: (v) => cubit.updateInput(
                                  input.copyWith(thalassemia: v),
                                  clearedFieldKey: 'thalassemia',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 36),

                      // Predict Risk CTA (long-press simulates error state for QA)
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 290),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _submit,
                                onLongPress: () => _submit(forceError: true),
                                child: const Text(
                                  'Predict Risk',
                                  style: TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'All 13 Fields are Required',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberFormField extends StatelessWidget {
  const _NumberFormField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.onChanged,
    this.errorText,
    this.decimal = false,
    this.inputFormatters,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final bool decimal;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.fieldLabel),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          style: AppTextStyles.body,
          decoration: InputDecoration(
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: BorderSide(
                color: hasError ? AppColors.riskHigh : AppColors.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: BorderSide(
                color: hasError ? AppColors.riskHigh : AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.riskHighText,
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }
}

class _DropdownFormField extends StatelessWidget {
  const _DropdownFormField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.fieldLabel),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          hint: Text(
            'Select',
            style: AppTextStyles.bodySecondary.copyWith(
              fontWeight: FontWeight.w300,
              color: AppColors.textHint,
            ),
          ),
          icon: const Icon(
            Icons.arrow_drop_down_rounded,
            color: AppColors.textSecondary,
          ),
          dropdownColor: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          style: AppTextStyles.body,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: BorderSide(
                color: hasError ? AppColors.riskHigh : AppColors.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: BorderSide(
                color: hasError ? AppColors.riskHigh : AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: onChanged,
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.riskHighText,
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }
}
