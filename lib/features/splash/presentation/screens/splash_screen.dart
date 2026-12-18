import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_typography.dart';
import '../../../../core/services/settings_service.dart';

/// Calm, serene animated Splash Screen showcasing Tarteel's emblem:
/// 1) Ambient emerald-gold glow + open Mushaf pages unfold
/// 2) Golden Mihrab arch draws smoothly along its path
/// 3) Three harmonic recitation bars rise with a gentle staggered pulse
/// 4) "ترتيل" title fades in, then transitions smoothly into Onboarding or Today.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _navTimer;

  late final Animation<double> _glowOpacity;
  late final Animation<double> _pagesReveal;
  late final Animation<double> _archDraw;
  late final Animation<double> _barsRise;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );

    _glowOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _pagesReveal = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.05, 0.50, curve: Curves.easeOutCubic),
    );
    _archDraw = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.22, 0.72, curve: Curves.easeInOutCubic),
    );
    _barsRise = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.48, 0.88, curve: Curves.easeOutBack),
    );
    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.58, 0.96, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.58, 0.96, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();

    _navTimer = Timer(const Duration(milliseconds: 1850), () {
      if (!mounted) return;
      final doneOnboarding =
          ref.read(appSettingsProvider).hasCompletedOnboarding;
      context.go(doneOnboarding ? '/today' : '/onboarding');
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.12),
            radius: 1.05,
            colors: [
              Color(0xFF174037),
              Color(0xFF0E2924),
              Color(0xFF081916),
            ],
          ),
        ),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Soft ambient golden aura
                      Opacity(
                        opacity: _glowOpacity.value * 0.42,
                        child: Container(
                          width: 170,
                          height: 170,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                const Color(0xFFD8B37B).withValues(alpha: 0.45),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      CustomPaint(
                        size: const Size.square(128),
                        painter: _AnimatedTarteelEmblemPainter(
                          pagesProgress: _pagesReveal.value,
                          archProgress: _archDraw.value,
                          barsProgress: _barsRise.value,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  FadeTransition(
                    opacity: _titleFade,
                    child: SlideTransition(
                      position: _titleSlide,
                      child: Column(
                        children: [
                          const Text(
                            'ترتيل',
                            style: TextStyle(
                              fontFamily: 'ScheherazadeNew',
                              fontSize: 40,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                              color: Color(0xFFF6F0E4),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'القرآن الكريم • الأذكار • السكينة',
                            style: TextStyle(
                              fontFamily: AppTypography.uiFont,
                              fontSize: 13.5,
                              letterSpacing: 0.4,
                              color: const Color(0xFFD8B37B)
                                  .withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 4),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AnimatedTarteelEmblemPainter extends CustomPainter {
  final double pagesProgress;
  final double archProgress;
  final double barsProgress;

  const _AnimatedTarteelEmblemPainter({
    required this.pagesProgress,
    required this.archProgress,
    required this.barsProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Open Mushaf pages unfolding gently from the center
    if (pagesProgress > 0) {
      final p = pagesProgress.clamp(0.0, 1.0);
      canvas.save();
      final center = Offset(w * 0.50, h * 0.85);
      canvas.translate(center.dx, center.dy);
      canvas.scale(0.75 + (0.25 * p), 0.75 + (0.25 * p));
      canvas.translate(-center.dx, -center.dy);

      final ivoryPaint = Paint()
        ..color = const Color(0xFFF6F0E4).withValues(alpha: p)
        ..style = PaintingStyle.fill;

      final leftWing = Path()
        ..moveTo(w * 0.50, h * 0.88)
        ..quadraticBezierTo(w * 0.37, h * 0.70, w * 0.10, h * 0.62)
        ..quadraticBezierTo(w * 0.20, h * 0.80, w * 0.50, h * 0.88)
        ..close();

      final rightWing = Path()
        ..moveTo(w * 0.50, h * 0.88)
        ..quadraticBezierTo(w * 0.63, h * 0.70, w * 0.90, h * 0.62)
        ..quadraticBezierTo(w * 0.80, h * 0.80, w * 0.50, h * 0.88)
        ..close();

      canvas.drawPath(leftWing, ivoryPaint);
      canvas.drawPath(rightWing, ivoryPaint);

      final sagePaint = Paint()
        ..color = const Color(0xFF7FA696).withValues(alpha: p)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.042
        ..strokeCap = StrokeCap.round;

      final underCurve = Path()
        ..moveTo(w * 0.14, h * 0.73)
        ..quadraticBezierTo(w * 0.33, h * 0.84, w * 0.48, h * 0.92)
        ..moveTo(w * 0.86, h * 0.73)
        ..quadraticBezierTo(w * 0.67, h * 0.84, w * 0.52, h * 0.92);
      canvas.drawPath(underCurve, sagePaint);
      canvas.restore();
    }

    // 2. Golden Mihrab Arch drawing smoothly from left & right up to the apex
    if (archProgress > 0) {
      final a = archProgress.clamp(0.0, 1.0);
      final goldPaint = Paint()
        ..color = const Color(0xFFD8B37B).withValues(alpha: 0.2 + (0.8 * a))
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.062
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final leftArch = Path()
        ..moveTo(w * 0.24, h * 0.66)
        ..lineTo(w * 0.24, h * 0.42)
        ..quadraticBezierTo(w * 0.24, h * 0.22, w * 0.50, h * 0.10);

      final rightArch = Path()
        ..moveTo(w * 0.76, h * 0.66)
        ..lineTo(w * 0.76, h * 0.42)
        ..quadraticBezierTo(w * 0.76, h * 0.22, w * 0.50, h * 0.10);

      for (final half in [leftArch, rightArch]) {
        for (final metric in half.computeMetrics()) {
          canvas.drawPath(
            metric.extractPath(0, metric.length * a),
            goldPaint,
          );
        }
      }
    }

    // 3. Three harmonic recitation waves rising smoothly inside the arch
    if (barsProgress > 0) {
      final b = barsProgress.clamp(0.0, 1.2);
      final alpha = barsProgress.clamp(0.0, 1.0);
      final wavePaint = Paint()
        ..color = const Color(0xFFD8B37B).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.062
        ..strokeCap = StrokeCap.round;

      void drawBar(double x, double topY, double bottomY, double factor) {
        final cy = (topY + bottomY) / 2;
        final halfLen = ((bottomY - topY) / 2) * factor;
        canvas.drawLine(
          Offset(x, cy - halfLen),
          Offset(x, cy + halfLen),
          wavePaint,
        );
      }

      final sideFactor = (b * 0.95).clamp(0.0, 1.0);
      final centerFactor = b.clamp(0.0, 1.05);
      drawBar(w * 0.39, h * 0.38, h * 0.51, sideFactor);
      drawBar(w * 0.50, h * 0.30, h * 0.57, centerFactor);
      drawBar(w * 0.61, h * 0.38, h * 0.51, sideFactor);
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedTarteelEmblemPainter oldDelegate) =>
      oldDelegate.pagesProgress != pagesProgress ||
      oldDelegate.archProgress != archProgress ||
      oldDelegate.barsProgress != barsProgress;
}
