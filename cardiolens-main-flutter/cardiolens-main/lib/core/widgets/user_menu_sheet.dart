import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/assessment/view_model/assessment_cubit.dart';
import '../../features/assessment/view_model/assessment_state.dart';
import '../../features/auth/view_model/auth_cubit.dart';
import '../../features/auth/view_model/auth_state.dart';
import '../memory/memory_manager.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Opened by tapping the `Dr` or `Au` avatar pill in the Dashboard header.
/// Allows role inspection, toggling a simulated network failure for the next
/// assessment run (to preview the Figma Error State screen cleanly), and Sign Out.
Future<void> showUserMenuSheet(BuildContext context) {
  final authState = context.read<AuthCubit>().state;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primaryTint,
                    child: Text(
                      authState.avatarInitials,
                      style: AppTextStyles.cardTitle.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authState.displayName,
                          style: AppTextStyles.cardTitle,
                        ),
                        Text(
                          authState.email.isEmpty
                              ? 'doctor@hospital.com'
                              : authState.email,
                          style: AppTextStyles.bodySecondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: AppColors.border),
              if (authState.role == UserRole.clinician)
                BlocBuilder<AssessmentCubit, AssessmentState>(
                  buildWhen: (p, c) =>
                      p.simulateNextError != c.simulateNextError,
                  builder: (context, assessmentState) {
                    return SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.primary,
                      title: const Text(
                        'Simulate analysis error on next run',
                        style: AppTextStyles.body,
                      ),
                      subtitle: const Text(
                        'Test the offline/error recovery flow without backend',
                        style: AppTextStyles.caption,
                      ),
                      value: assessmentState.simulateNextError,
                      onChanged: (value) {
                        context
                            .read<AssessmentCubit>()
                            .setSimulateNextError(value);
                      },
                    );
                  },
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.cleaning_services_outlined,
                  color: AppColors.primary,
                ),
                title: const Text(
                  'Clear transient caches',
                  style: AppTextStyles.body,
                ),
                subtitle: const Text(
                  'Release decoded images & report preview memory',
                  style: AppTextStyles.caption,
                ),
                onTap: () {
                  MemoryManager.instance.trimMemory(aggressive: true);
                  Navigator.of(sheetContext).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Transient memory caches trimmed.'),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await context.read<AuthCubit>().signOut();
                    if (context.mounted) {
                      context.go('/login');
                    }
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Sign Out / Switch Role'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
