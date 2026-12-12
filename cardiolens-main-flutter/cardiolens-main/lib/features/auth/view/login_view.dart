import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/brand_logo.dart';
import '../view_model/auth_cubit.dart';
import '../view_model/auth_state.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final role = await context.read<AuthCubit>().signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
    if (!mounted || role == null) return;
    if (role == UserRole.auditor) {
      context.go('/auditor');
    } else {
      context.go('/clinician/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
              child: BlocBuilder<AuthCubit, AuthState>(
                builder: (context, state) {
                  final isLoading = state.status == AuthStatus.authenticating;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),
                      const AnimatedEntrance(
                        child: Center(
                          child: CardioLensHeartIcon(width: 118),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const AnimatedEntrance(
                        delay: Duration(milliseconds: 70),
                        child: Center(child: CardioLensWordmark(fontSize: 40)),
                      ),
                      const SizedBox(height: 4),
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 120),
                        child: Text(
                          'Explainable heart risk prediction',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.subtitle.copyWith(fontSize: 17),
                        ),
                      ),
                      const SizedBox(height: 36),
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 170),
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Welcome Back !',
                            style: AppTextStyles.heroTitle.copyWith(
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 210),
                        child: Text(
                          'sign in to continue to your dashboard',
                          style: AppTextStyles.subtitle.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 250),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Email',
                              style: AppTextStyles.screenTitle.copyWith(
                                fontSize: 20,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _emailController,
                              focusNode: _emailFocus,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              onChanged: (_) =>
                                  context.read<AuthCubit>().clearError(),
                              onSubmitted: (_) => _passwordFocus.requestFocus(),
                              decoration: const InputDecoration(
                                hintText: 'name@hospital.com',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 300),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Password',
                              style: AppTextStyles.screenTitle.copyWith(
                                fontSize: 20,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _passwordController,
                              focusNode: _passwordFocus,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onChanged: (_) =>
                                  context.read<AuthCubit>().clearError(),
                              onSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                hintText: 'Enter Your Password',
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        child: state.errorMessage != null
                            ? Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: Semantics(
                                  liveRegion: true,
                                  container: true,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.riskHighBannerBg,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.riskHigh,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.error_outline_rounded,
                                          size: 18,
                                          color: AppColors.riskHighText,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            state.errorMessage!,
                                            style:
                                                AppTextStyles.caption.copyWith(
                                              color: AppColors.riskHighText,
                                              fontWeight: FontWeight.w500,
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
                      const SizedBox(height: 44),
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 350),
                        child: SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            onPressed: isLoading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Sign In',
                                    style: TextStyle(
                                      fontFamily: AppTextStyles.fontFamily,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
