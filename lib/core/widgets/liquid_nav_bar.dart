import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';

class LiquidNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const LiquidNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Bespoke Floating Pill "Liquid Orb" (Style 3) Bottom Navigation Bar:
/// - Exact C1-continuous tangent-circle geometry: concentric circular cradle
///   with a uniform 7px curved air-gap around the floating golden orb
/// - Smooth outward liquid shoulder fillets & rounded oval pill ends
/// - Full RTL accuracy & theme-aware colors (Dawn, Emerald, Warm Cream, Sepia)
class LiquidOrbNavBar extends StatefulWidget {
  final List<LiquidNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const LiquidOrbNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<LiquidOrbNavBar> createState() => _LiquidOrbNavBarState();
}

class _LiquidOrbNavBarState extends State<LiquidOrbNavBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _posAnim;
  double _currentPos = 0;

  @override
  void initState() {
    super.initState();
    _currentPos = widget.currentIndex.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _posAnim = AlwaysStoppedAnimation<double>(_currentPos);
  }

  @override
  void didUpdateWidget(covariant LiquidOrbNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      final begin = _posAnim.value;
      final end = widget.currentIndex.toDouble();
      _posAnim = Tween<double>(begin: begin, end: end).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );
      _controller
        ..reset()
        ..forward();
      _currentPos = end;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    const double barHeight = 60;
    const double orbRadius = 23;
    const double orbSize = orbRadius * 2; // 46
    const double orbCenterOffsetAboveBar = 4; // cy = -4 in bar-local coords
    const double topAllowance = orbRadius + orbCenterOffsetAboveBar + 2; // 29
    const double horizontalMargin = 16;
    final bottomPadding = (bottomInset - 14).clamp(10.0, 22.0);
    const double innerHorizontalInset = 24;

    final barColor = c.surface;
    final borderColor = c.isDark
        ? Colors.white.withValues(alpha: 0.14)
        : c.borderSubtle;
    final orbColor = c.gold;
    final orbIconColor = c.isDark ? c.background : const Color(0xFFFFFCF7);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalMargin,
        0,
        horizontalMargin,
        bottomPadding,
      ),
      child: SizedBox(
        height: barHeight + topAllowance,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final innerWidth = width - (innerHorizontalInset * 2);
            final count = widget.items.length;
            final slotWidth = innerWidth / count;

            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final animIdx = _posAnim.value;
                final visualIdx = isRtl ? (count - 1 - animIdx) : animIdx;
                final centerX =
                    innerHorizontalInset + ((visualIdx + 0.5) * slotWidth);

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 1. Floating Oval Pill Bar with Exact Concentric Cradle
                    Positioned(
                      left: 0,
                      right: 0,
                      top: topAllowance,
                      bottom: 0,
                      child: CustomPaint(
                        painter: _TangentLiquidPillPainter(
                          centerX: centerX,
                          orbCenterY: -orbCenterOffsetAboveBar,
                          cradleRadius: orbRadius + 7, // Exact 7px curved gap
                          filletRadius: 10,
                          barColor: barColor,
                          borderColor: borderColor,
                          shadowColor: c.isDark
                              ? Colors.black.withValues(alpha: 0.36)
                              : c.shadowColor,
                        ),
                      ),
                    ),

                    // 2. Elevated Glowing Floating Orb
                    Positioned(
                      left: centerX - orbRadius,
                      top: topAllowance - orbCenterOffsetAboveBar - orbRadius,
                      child: IgnorePointer(
                        child: Container(
                          width: orbSize,
                          height: orbSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color.lerp(orbColor, Colors.white, 0.20)!,
                                orbColor,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: orbColor.withValues(alpha: 0.44),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            transitionBuilder: (child, anim) => ScaleTransition(
                              scale: CurvedAnimation(
                                parent: anim,
                                curve: Curves.easeOutBack,
                              ),
                              child: FadeTransition(
                                opacity: anim,
                                child: child,
                              ),
                            ),
                            child: Icon(
                              widget.items[widget.currentIndex].activeIcon,
                              key: ValueKey(widget.currentIndex),
                              size: 22,
                              color: orbIconColor,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 3. Interactive Tab Targets & Inactive Icons
                    Positioned(
                      left: innerHorizontalInset,
                      right: innerHorizontalInset,
                      top: topAllowance,
                      height: barHeight,
                      child: Row(
                        children: List.generate(count, (idx) {
                          final item = widget.items[idx];
                          final distance =
                              (animIdx - idx).abs().clamp(0.0, 1.0);
                          final inactiveOpacity =
                              Curves.easeIn.transform(distance);

                          return Expanded(
                            child: Tooltip(
                              message: item.label,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  widget.onTap(idx);
                                },
                                child: Center(
                                  child: Opacity(
                                    opacity: inactiveOpacity,
                                    child: Transform.translate(
                                      offset: Offset(
                                        0,
                                        (1 - inactiveOpacity) * 10,
                                      ),
                                      child: Icon(
                                        item.icon,
                                        size: 23,
                                        color: c.textSecondary
                                            .withValues(alpha: 0.85),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _TangentLiquidPillPainter extends CustomPainter {
  final double centerX;
  final double orbCenterY;
  final double cradleRadius;
  final double filletRadius;
  final Color barColor;
  final Color borderColor;
  final Color shadowColor;

  const _TangentLiquidPillPainter({
    required this.centerX,
    required this.orbCenterY,
    required this.cradleRadius,
    required this.filletRadius,
    required this.barColor,
    required this.borderColor,
    required this.shadowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final r = (size.height / 2).clamp(20.0, 26.0); // Smooth oval pill corners
    final rSum = cradleRadius + filletRadius;
    final dy = filletRadius - orbCenterY;
    final dxFillet = math.sqrt(math.max(0.0, (rSum * rSum) - (dy * dy)));

    // Exact tangent angle between fillet circle and concentric cradle circle
    final theta = math.atan2(dy, dxFillet);
    final cosT = math.cos(theta);
    final sinT = math.sin(theta);

    // Clamp cx safely so fillets never overlap the pill's outer corner arcs
    final minCx = r + dxFillet;
    final maxCx = size.width - r - dxFillet;
    final cx = minCx < maxCx ? centerX.clamp(minCx, maxCx) : size.width / 2;

    final leftFilletStartX = cx - dxFillet;
    final rightFilletEndX = cx + dxFillet;

    final leftTangent = Offset(
      cx - (cradleRadius * cosT),
      orbCenterY + (cradleRadius * sinT),
    );
    final rightTangent = Offset(
      cx + (cradleRadius * cosT),
      orbCenterY + (cradleRadius * sinT),
    );

    final path = Path()
      ..moveTo(r, 0)
      ..lineTo(leftFilletStartX, 0)
      // Left tangent liquid shoulder (clockwise)
      ..arcToPoint(
        leftTangent,
        radius: Radius.circular(filletRadius),
        clockwise: true,
      )
      // Exact concentric circular cradle hugging the orb (counter-clockwise)
      ..arcToPoint(
        rightTangent,
        radius: Radius.circular(cradleRadius),
        clockwise: false,
      )
      // Right tangent liquid shoulder (clockwise)
      ..arcToPoint(
        Offset(rightFilletEndX, 0),
        radius: Radius.circular(filletRadius),
        clockwise: true,
      )
      ..lineTo(size.width - r, 0)
      // Right pill end
      ..arcToPoint(
        Offset(size.width, r),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(size.width, size.height - r)
      ..arcToPoint(
        Offset(size.width - r, size.height),
        radius: Radius.circular(r),
        clockwise: true,
      )
      // Bottom flat edge
      ..lineTo(r, size.height)
      // Left pill end
      ..arcToPoint(
        Offset(0, size.height - r),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(0, r)
      ..arcToPoint(
        Offset(r, 0),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..close();

    // Soft floating elevation shadow
    canvas.drawShadow(path, shadowColor, 16, false);

    // Fill
    canvas.drawPath(
      path,
      Paint()
        ..color = barColor
        ..style = PaintingStyle.fill,
    );

    // Crisp hairline border following the entire oval & tangent cradle
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _TangentLiquidPillPainter oldDelegate) =>
      oldDelegate.centerX != centerX ||
      oldDelegate.barColor != barColor ||
      oldDelegate.borderColor != borderColor;
}
