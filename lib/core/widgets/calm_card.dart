import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// Signature soft-elevated sanctuary card with whisper-quiet shadow
/// and 8-point grid padding.
class CalmCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Gradient? gradient;
  final Color? borderColor;
  final double borderRadius;
  final bool showShadow;

  const CalmCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.s24),
    this.onTap,
    this.backgroundColor,
    this.gradient,
    this.borderColor,
    this.borderRadius = AppSpacing.cardRadius,
    this.showShadow = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(borderRadius);
    final defaultBg = c.isDark
        ? Colors.white.withValues(alpha: 0.07)
        : c.surface;
    final defaultBorder = c.isDark
        ? Colors.white.withValues(alpha: 0.14)
        : c.borderSubtle;

    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: radius,
        border: gradient != null
            ? Border.all(color: borderColor ?? defaultBorder)
            : null,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: c.shadowColor,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: gradient == null
            ? (backgroundColor ?? defaultBg)
            : Colors.transparent,
        shape: gradient == null
            ? RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: borderColor ?? defaultBorder),
              )
            : null,
        borderRadius: gradient != null ? radius : null,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// Calm grouped container that holds multiple related rows inside one surface
/// separated by subtle hairline dividers — eliminating card-soup clutter.
class CalmSectionGroup extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  final double dividerIndent;
  final double borderRadius;

  const CalmSectionGroup({
    super.key,
    required this.children,
    this.padding,
    this.dividerIndent = 64,
    this.borderRadius = AppSpacing.cardRadius,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      decoration: BoxDecoration(
        color: c.isDark
            ? Colors.white.withValues(alpha: 0.07)
            : c.surface,
        borderRadius: radius,
        border: Border.all(
          color: c.isDark
              ? Colors.white.withValues(alpha: 0.14)
              : c.borderSubtle,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ?? EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: dividerIndent,
                  endIndent: AppSpacing.s16,
                  color: c.borderSubtle,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A calm, unified pill-style segmented control that replaces scattered chips.
class CalmSegmentedControl extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const CalmSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.isDark
            ? Colors.white.withValues(alpha: 0.06)
            : c.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final selected = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (i != selectedIndex) {
                  HapticFeedback.selectionClick();
                  onChanged(i);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? (c.isDark
                            ? Colors.white.withValues(alpha: 0.14)
                            : c.surface)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: c.shadowColor,
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTypography.uiFont,
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? c.accent : c.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
