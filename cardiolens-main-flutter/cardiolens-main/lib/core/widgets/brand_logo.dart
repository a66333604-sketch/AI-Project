import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Renders the exact CardioLens heart + ECG SVG emblem from Figma.
/// Optionally animates a subtle medical heartbeat pulse while respecting
/// the system's reduced-motion preference.
class CardioLensHeartIcon extends StatefulWidget {
  const CardioLensHeartIcon({
    super.key,
    this.width = 128,
    this.pulse = false,
  });

  final double width;
  final bool pulse;

  @override
  State<CardioLensHeartIcon> createState() => _CardioLensHeartIconState();
}

class _CardioLensHeartIconState extends State<CardioLensHeartIcon>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _scale;

  @override
  void initState() {
    super.initState();
    if (widget.pulse) {
      _initPulse();
    }
  }

  void _initPulse() {
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..repeat();
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.08)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 18,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.08, end: 0.98)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 14,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.98, end: 1.05)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 16,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.05, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: ConstantTween(1.0),
        weight: 32,
      ),
    ]).animate(controller);
    _controller = controller;
  }

  @override
  void didUpdateWidget(covariant CardioLensHeartIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulse && _controller == null) {
      _initPulse();
    } else if (!widget.pulse && _controller != null) {
      _controller?.dispose();
      _controller = null;
      _scale = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.width * (127.0 / 146.0);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final emblem = RepaintBoundary(
      child: SizedBox(
        width: widget.width,
        height: height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SvgPicture.asset(
              'assets/svg/logo_heart.svg',
              width: widget.width,
              height: height,
              excludeFromSemantics: true,
            ),
            Padding(
              padding: EdgeInsets.only(bottom: height * 0.04),
              child: SvgPicture.asset(
                'assets/svg/logo_ecg.svg',
                width: widget.width * 0.68,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
      ),
    );

    if (!widget.pulse || disableAnimations || _scale == null) {
      return Semantics(
        label: 'CardioLens logo',
        image: true,
        child: emblem,
      );
    }

    return Semantics(
      label: 'CardioLens logo',
      image: true,
      child: ScaleTransition(scale: _scale!, child: emblem),
    );
  }
}

/// Two-tone wordmark matching Figma: "Cardio" (dark) + "Lens" (primary teal).
class CardioLensWordmark extends StatelessWidget {
  const CardioLensWordmark({
    super.key,
    this.fontSize = 40,
  });

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: AppTextStyles.displayBrand.copyWith(fontSize: fontSize),
        children: const [
          TextSpan(
            text: 'Cardio',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          TextSpan(
            text: 'Lens',
            style: TextStyle(color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}
