import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/animated_entrance.dart';
import '../../../core/widgets/brand_logo.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;
  late final Animation<double> _floatOffset;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _floatOffset = Tween<double>(begin: -5, end: 5).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 8),
                  const AnimatedEntrance(
                    child: CardioLensHeartIcon(width: 118, pulse: true),
                  ),
                  const SizedBox(height: 12),
                  const AnimatedEntrance(
                    delay: Duration(milliseconds: 80),
                    child: CardioLensWordmark(fontSize: 40),
                  ),
                  const SizedBox(height: 6),
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 140),
                    child: Text(
                      'Explainable heart risk prediction',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.subtitle.copyWith(fontSize: 17),
                    ),
                  ),
                  const SizedBox(height: 24),
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 200),
                    child: AnimatedBuilder(
                      animation: _floatOffset,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(
                            0,
                            reduceMotion ? 0 : _floatOffset.value,
                          ),
                          child: child,
                        );
                      },
                      child: RepaintBoundary(
                        child: Semantics(
                          label:
                              'Illustration of heart risk analytics and ECG monitoring',
                          image: true,
                          child: SvgPicture.asset(
                            'assets/svg/hero_illustration.svg',
                            width: 300,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 260),
                    child: Semantics(
                      header: true,
                      child: Text(
                        'AI-Powered insights for better heart health',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.heroTitle,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 300),
                    child: Container(
                      width: 35,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 340),
                    child: Text(
                      'Get accurate heart disease risk predictions with clear '
                      'explanations of the factors that matter most',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.subtitle.copyWith(
                        fontSize: 14.5,
                        letterSpacing: 0.25,
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),
                  AnimatedEntrance(
                    delay: const Duration(milliseconds: 400),
                    child: SizedBox(
                      width: 264,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () => context.go('/login'),
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Sign In',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 24),
                            Icon(Icons.arrow_right_alt_rounded, size: 28),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
