import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Verified Source Badge (التوثيق الشفاف وفضل الذكر).
/// Tapping opens a calm bottom sheet explaining the authenticity & spiritual virtue.
class VerifiedSourceBadge extends StatelessWidget {
  final String source;
  final String? virtue;

  const VerifiedSourceBadge({
    super.key,
    required this.source,
    this.virtue,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasVirtue = virtue != null && virtue!.trim().isNotEmpty;

    return Semantics(
      button: hasVirtue,
      label: 'المصدر: $source',
      child: InkWell(
        onTap: hasVirtue ? () => _showVirtueSheet(context) : null,
        borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: c.goldSoft,
            borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
            border: Border.all(color: c.gold.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.verified_rounded,
                size: 15,
                color: c.gold,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              if (hasVirtue) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: c.textSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showVirtueSheet(BuildContext context) {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s24,
              AppSpacing.s8,
              AppSpacing.s24,
              AppSpacing.s24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: c.goldSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.verified_rounded, color: c.gold),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'التوثيق وفضل الذكر',
                            style: Theme.of(ctx).textTheme.titleMedium,
                          ),
                          Text(
                            source,
                            style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                                  color: c.gold,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  decoration: BoxDecoration(
                    color: c.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppSpacing.innerRadius),
                  ),
                  child: Text(
                    virtue!,
                    style: Theme.of(ctx).textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
