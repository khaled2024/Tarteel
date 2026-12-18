import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/dawn_atmosphere.dart';

/// Tab 3: «الأذكار والدعاء» — Redesigned in Dawn Serenity style:
/// - Editorial DawnPageHeader
/// - Time-aware Featured Adhkar Hero Card (Morning / Evening / Sleep)
/// - 4 Circular Sanctuary Actions (كيف تشعر؟ • مساحتي • السبحة • الرقية)
/// - Grouped Frosted Lists for Hisn Al-Muslim & Sacred Knowledge
class AdhkarHubScreen extends ConsumerWidget {
  const AdhkarHubScreen({super.key});

  IconData _iconForName(String name) {
    switch (name) {
      case 'wb_sunny_rounded':
        return Icons.wb_sunny_outlined;
      case 'nights_stay_rounded':
        return Icons.nights_stay_outlined;
      case 'bedtime_rounded':
        return Icons.bedtime_outlined;
      case 'mosque_rounded':
        return Icons.mosque_outlined;
      case 'healing_rounded':
        return Icons.healing_outlined;
      case 'favorite_rounded':
        return Icons.favorite_border_rounded;
      case 'auto_awesome_rounded':
        return Icons.auto_awesome_outlined;
      default:
        return Icons.shield_outlined;
    }
  }

  ({String slug, String title, String subtitle, IconData icon})
      _timeAwareFeatured() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) {
      return (
        slug: 'morning',
        title: 'أذكار الصباح',
        subtitle: 'ابدأ يومك بحصن من الذكر والسكينة',
        icon: Icons.wb_sunny_outlined,
      );
    } else if (hour >= 12 && hour < 21) {
      return (
        slug: 'evening',
        title: 'أذكار المساء',
        subtitle: 'ختام هادئ ليومك وطمأنينة للقلب',
        icon: Icons.nights_stay_outlined,
      );
    }
    return (
      slug: 'sleep',
      title: 'أذكار النوم',
      subtitle: 'نم في حفظ الله وكنفه الهادئ',
      icon: Icons.bedtime_outlined,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final categories = ref.watch(contentDatabaseProvider).getAdhkarCategories();
    final featured = _timeAwareFeatured();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 120),
          children: [
            // 1. Editorial Dawn Header
            const DawnPageHeader(
              title: 'الأذكار والدعاء',
              subtitle: 'حصن المسلم وأدعية موثقة المصدر',
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpacing.s8),

                  // 2. Time-Aware Featured Adhkar Hero Card
                  DawnReveal(
                    delayMs: 60,
                    child: CalmCard(
                    padding: const EdgeInsets.all(20),
                    borderRadius: 24,
                    borderColor: c.gold.withValues(alpha: 0.35),
                    onTap: () => context.push('/adhkar/read/${featured.slug}'),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c.goldSoft,
                            border: Border.all(
                              color: c.gold.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Icon(featured.icon, color: c.gold, size: 24),
                        ),
                        const SizedBox(width: AppSpacing.s16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مناسب لوقتك الآن',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: c.gold),
                              ),
                              Text(
                                featured.title,
                                style: TextStyle(
                                  fontFamily: 'ScheherazadeNew',
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                featured.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: c.gold,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'ابدأ',
                            style: TextStyle(
                              fontFamily: AppTypography.uiFont,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: c.isDark
                                  ? c.background
                                  : const Color(0xFFFFFCF7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ),

                  const SizedBox(height: AppSpacing.s24),

                  // 3. Circular Sanctuary Actions Row
                  DawnReveal(
                    delayMs: 140,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        DawnCircularAction(
                          icon: Icons.favorite_border_rounded,
                          label: 'كيف تشعر؟',
                          onTap: () => context.push('/mood-duas'),
                        ),
                        DawnCircularAction(
                          icon: Icons.volunteer_activism_outlined,
                          label: 'مساحتي',
                          onTap: () => context.push('/sanctuary'),
                        ),
                        DawnCircularAction(
                          icon: Icons.grain_rounded,
                          label: 'السبحة',
                          onTap: () => context.push('/tasbih'),
                        ),
                        DawnCircularAction(
                          icon: Icons.shield_outlined,
                          label: 'الرقية',
                          onTap: () => context.push('/adhkar/read/ruqyah'),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.s32),

                  // 4. Hisn Al-Muslim Grouped Section
                  Text(
                    'حصن المسلم',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  CalmSectionGroup(
                    dividerIndent: 68,
                    children: [
                      for (final cat in categories)
                        InkWell(
                          onTap: () {
                            if (cat.slug == 'mood_duas') {
                              context.push('/mood-duas');
                            } else {
                              context.push('/adhkar/read/${cat.slug}');
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: c.goldSoft,
                                  ),
                                  child: Icon(
                                    _iconForName(cat.iconName),
                                    color: c.gold,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cat.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        cat.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  ArabicNormalizer.toArabicDigits(
                                    cat.itemCount,
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(color: c.gold),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.s32),

                  // 5. Sacred Knowledge Section
                  Text(
                    'المعرفة والتزكية',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.s12),

                  CalmSectionGroup(
                    dividerIndent: 68,
                    children: [
                      InkWell(
                        onTap: () => context.push('/names-of-allah'),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.s16),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: c.goldSoft,
                                ),
                                child: Icon(
                                  Icons.auto_awesome_outlined,
                                  color: c.gold,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'أسماء الله الحسنى الـ ٩٩',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      'معنى كل اسم جليل مع دعاء عملي',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: c.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => context.push('/hadiths'),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.s16),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: c.goldSoft,
                                ),
                                child: Icon(
                                  Icons.menu_book_outlined,
                                  color: c.gold,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'الأربعون النووية وأحاديث السكينة',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      'أحاديث صحيحة موثقة بشرح وجيز',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: c.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
