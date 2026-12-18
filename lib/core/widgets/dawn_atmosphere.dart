import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// Signature "Dawn Serenity" (السكينة الفجرية) atmospheric canvas:
/// Deep slate-navy to dusk indigo gradient + gently breathing warm golden
/// horizon glow + whisper-faint geometric lattice texture.
class DawnAtmosphere extends StatefulWidget {
  final Widget child;
  final bool showLattice;

  const DawnAtmosphere({
    super.key,
    required this.child,
    this.showLattice = true,
  });

  @override
  State<DawnAtmosphere> createState() => _DawnAtmosphereState();
}

class _DawnAtmosphereState extends State<DawnAtmosphere>
    with SingleTickerProviderStateMixin {
  late final AnimationController _auraController;

  @override
  void initState() {
    super.initState();
    _auraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _auraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (!c.isDark) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              c.background,
              Color.lerp(c.background, c.gold, 0.05)!,
            ],
          ),
        ),
        child: widget.child,
      );
    }

    final isEmerald = c.preset == TarteelThemePreset.emeraldNight;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Deep slate-navy (Dawn) or Deep Emerald gradient
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isEmerald
                  ? const [
                      Color(0xFF081713),
                      Color(0xFF112E26),
                      Color(0xFF0A1C17),
                    ]
                  : const [
                      Color(0xFF131B2A),
                      Color(0xFF1C273B),
                      Color(0xFF172133),
                    ],
            ),
          ),
        ),
        // 2. Gently breathing warm golden-amber horizon glow
        AnimatedBuilder(
          animation: _auraController,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_auraController.value);
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, 0.22 + (t * 0.05)),
                  radius: 0.88 + (t * 0.14),
                  colors: [
                    const Color(0xFFD6B17A).withValues(alpha: 0.14 + (t * 0.06)),
                    const Color(0xFFD6B17A).withValues(alpha: 0.04 + (t * 0.02)),
                    Colors.transparent,
                  ],
                ),
              ),
            );
          },
        ),
        // 3. Whisper-faint Islamic geometric lattice
        if (widget.showLattice)
          IgnorePointer(
            child: CustomPaint(
              painter: _SubtleLatticePainter(
                color: Colors.white.withValues(alpha: 0.028),
              ),
            ),
          ),
        widget.child,
      ],
    );
  }
}

class _SubtleLatticePainter extends CustomPainter {
  final Color color;
  const _SubtleLatticePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    const step = 44.0;
    for (double y = 0; y < size.height + step; y += step) {
      for (double x = 0; x < size.width + step; x += step) {
        final center = Offset(x, y);
        const r = step * 0.42;
        final path = Path();
        for (int i = 0; i < 8; i++) {
          final angle = (i * math.pi / 4);
          final px = center.dx + r * math.cos(angle);
          final py = center.dy + r * math.sin(angle);
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SubtleLatticePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Smooth staggered fade + gentle upward glide entrance animation.
class DawnReveal extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final int durationMs;
  final double offsetY;

  const DawnReveal({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 520,
    this.offsetY = 16,
  });

  @override
  State<DawnReveal> createState() => _DawnRevealState();
}

class _DawnRevealState extends State<DawnReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.durationMs),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _slide = Tween<double>(begin: widget.offsetY, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    if (widget.delayMs == 0) {
      _controller.forward();
    } else {
      Future<void>.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(
            offset: Offset(0, _slide.value),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Tactile circular frosted quick-action button with spring press animation
/// and subtle golden glow halo.
class DawnCircularAction extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const DawnCircularAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  State<DawnCircularAction> createState() => _DawnCircularActionState();
}

class _DawnCircularActionState extends State<DawnCircularAction> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutBack,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _pressed
                    ? c.gold.withValues(alpha: 0.18)
                    : (c.isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : c.surface),
                border: Border.all(
                  color: _pressed
                      ? c.gold.withValues(alpha: 0.55)
                      : (c.isDark
                            ? Colors.white.withValues(alpha: 0.15)
                            : c.borderSubtle),
                ),
                boxShadow: _pressed
                    ? [
                        BoxShadow(
                          color: c.gold.withValues(alpha: 0.22),
                          blurRadius: 16,
                        ),
                      ]
                    : null,
              ),
              child: Icon(widget.icon, color: c.gold, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              widget.label,
              style: TextStyle(
                fontFamily: AppTypography.uiFont,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: c.textBody,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Delicate 8-point golden Islamic rosette ornament for framing verses.
class DawnVerseOrnament extends StatelessWidget {
  final double size;
  const DawnVerseOrnament({super.key, this.size = 16});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RosettePainter(color: c.gold.withValues(alpha: 0.78)),
      ),
    );
  }
}

class _RosettePainter extends CustomPainter {
  final Color color;
  const _RosettePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width * 0.48;
    final inner = size.width * 0.22;
    final path = Path();
    for (int i = 0; i < 16; i++) {
      final r = i.isEven ? outer : inner;
      final angle = (i * math.pi / 8);
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    canvas.drawCircle(center, size.width * 0.08, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RosettePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Animated 3-bar golden audio equalizer wave for active radio/recitation.
class DawnAudioWave extends StatefulWidget {
  final bool active;
  final Color? color;
  const DawnAudioWave({super.key, required this.active, this.color});

  @override
  State<DawnAudioWave> createState() => _DawnAudioWaveState();
}

class _DawnAudioWaveState extends State<DawnAudioWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.active) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant DawnAudioWave oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final barColor = widget.color ?? context.colors.gold;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final h1 = widget.active ? 7 + (math.sin(t * math.pi) * 11) : 6.0;
        final h2 = widget.active ? 16 - (math.sin(t * math.pi) * 8) : 11.0;
        final h3 = widget.active ? 8 + (math.cos(t * math.pi) * 9) : 6.0;
        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _bar(h1, barColor),
              const SizedBox(width: 3),
              _bar(h2, barColor),
              const SizedBox(width: 3),
              _bar(h3, barColor),
            ],
          ),
        );
      },
    );
  }

  Widget _bar(double height, Color color) {
    return Container(
      width: 3,
      height: height.clamp(4.0, 18.0),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}

/// Bespoke Islamic 8-point octagonal medallion badge for Surah & Juz numbers.
class DawnNumberMedallion extends StatelessWidget {
  final String label;
  final bool highlighted;
  final double size;

  const DawnNumberMedallion({
    super.key,
    required this.label,
    this.highlighted = false,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: size * 0.72,
              height: size * 0.72,
              decoration: BoxDecoration(
                color: highlighted
                    ? c.gold.withValues(alpha: 0.20)
                    : (c.isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : c.accentSoft),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: highlighted
                      ? c.gold.withValues(alpha: 0.7)
                      : c.gold.withValues(alpha: 0.30),
                  width: 1,
                ),
              ),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTypography.uiFont,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: highlighted ? c.gold : c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Editorial Dawn Serenity top header (replaces standard Material AppBar).
class DawnPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;

  const DawnPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s24,
        AppSpacing.s12,
        AppSpacing.s24,
        AppSpacing.s8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showBack) ...[
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: IconButton.styleFrom(
                backgroundColor: c.isDark
                    ? Colors.white.withValues(alpha: 0.07)
                    : c.surface,
                foregroundColor: c.textPrimary,
              ),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 17),
            ),
            const SizedBox(width: AppSpacing.s12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                    height: 1.15,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: c.textSecondary,
                          fontSize: 13,
                        ),
                  ),
                ],
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Silky 60/120fps Dawn Serenity Slider that tracks drag locally without
/// spamming SharedPreferences or heavy parent rebuilds on every pixel.
class SmoothDawnSlider extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final ValueChanged<double>? onLiveChanged;
  final ValueChanged<double> onCommitted;
  final double trackHeight;
  final double thumbRadius;

  const SmoothDawnSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.onLiveChanged,
    required this.onCommitted,
    this.trackHeight = 5,
    this.thumbRadius = 9.5,
  });

  @override
  State<SmoothDawnSlider> createState() => _SmoothDawnSliderState();
}

class _SmoothDawnSliderState extends State<SmoothDawnSlider> {
  double? _dragValue;
  int? _lastHapticStep;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final effective = (_dragValue ?? widget.value).clamp(widget.min, widget.max);

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: widget.trackHeight,
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: RoundSliderThumbShape(
          enabledThumbRadius: widget.thumbRadius,
          elevation: 2.5,
          pressedElevation: 5,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
        activeTrackColor: c.gold,
        inactiveTrackColor: c.isDark
            ? Colors.white.withValues(alpha: 0.14)
            : c.gold.withValues(alpha: 0.20),
        thumbColor: c.gold,
        overlayColor: c.gold.withValues(alpha: 0.18),
        activeTickMarkColor: Colors.transparent,
        inactiveTickMarkColor: Colors.transparent,
        showValueIndicator: ShowValueIndicator.never,
      ),
      child: Slider(
        value: effective,
        min: widget.min,
        max: widget.max,
        onChangeStart: (v) {
          _lastHapticStep = v.round();
          setState(() => _dragValue = v);
        },
        onChanged: (v) {
          setState(() => _dragValue = v);
          final step = v.round();
          if (step != _lastHapticStep && (widget.max - widget.min) <= 40) {
            _lastHapticStep = step;
            HapticFeedback.selectionClick();
          }
          widget.onLiveChanged?.call(v);
        },
        onChangeEnd: (v) {
          final finalVal = v.roundToDouble().clamp(widget.min, widget.max);
          setState(() => _dragValue = null);
          widget.onCommitted(finalVal);
        },
      ),
    );
  }
}
