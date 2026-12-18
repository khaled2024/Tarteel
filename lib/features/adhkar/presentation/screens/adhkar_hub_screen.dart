import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';

/// Tab 3: «الأذكار والدعاء»
/// Clean progressive-disclosure hub for Morning/Evening/Sleep Adhkar, Guided Ruqyah,
/// Mood Duas ("كيف تشعر الآن؟"), Personal Dua Sanctuary, 99 Names of Allah, and 40 Nawawi.
class AdhkarHubScreen extends ConsumerWidget {
  const AdhkarHubScreen({super.key});

  IconData _iconForName(String name) {
    switch (name) {
      case 'wb_sunny_rounded':
        return Icons.wb_sunny_rounded;
      case 'nights_stay_rounded':
        return Icons.nights_stay_rounded;
      case 'bedtime_rounded':
        return Icons.bedtime_rounded;
      case 'mosque_rounded':
        return Icons.mosque_rounded;
      case 'healing_rounded':
        return Icons.healing_rounded;
      case 'favorite_rounded':
        return Icons.favorite_rounded;
      case 'auto_awesome_rounded':
        return Icons.auto_awesome_rounded;
      default:
        return Icons.shield_rounded;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final categories = ref.watch(contentDatabaseProvider).getAdhkarCategories();

    return Scaffold(
      appBar: AppBar(
        title: const Text('الأذكار والدعاء'),
        actions: [
          IconButton(
            tooltip: 'السبحة الهادئة',
            onPressed: () => context.push('/tasbih'),
            icon: const Icon(Icons.touch_app_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s24,
            AppSpacing.s12,
            AppSpacing.s24,
            AppSpacing.s32,
          ),
          children: [
            // Featured Personal & Emotional Sanctuary Row
            Row(
              children: [
                Expanded(
                  child: CalmCard(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    showShadow: false,
                    onTap: () => context.push('/mood-duas'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: c.goldSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.favorite_rounded, color: c.gold),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        Text(
                          'كيف تشعر الآن؟',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'آية ودعاء يلامس قلبك',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: CalmCard(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    showShadow: false,
                    onTap: () => context.push('/sanctuary'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.volunteer_activism_rounded,
                            color: c.accent,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        Text(
                          'مساحتي الخاصة',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'أدعيتي ودعاء بظهر الغيب',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s24),

            Text(
              'حصن المسلم والأذكار الموثقة',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),

            CalmSectionGroup(
              dividerIndent: 72,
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
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: cat.slug == 'ruqyah'
                                  ? c.goldSoft
                                  : c.accentSoft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              _iconForName(cat.iconName),
                              color: cat.slug == 'ruqyah' ? c.gold : c.accent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cat.title,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  cat.subtitle,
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
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: c.surfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              ArabicNormalizer.toArabicDigits(cat.itemCount),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: c.textPrimary,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: AppSpacing.s24),
            Text(
              'المعرفة الإيمانية والتزكية',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),

            CalmSectionGroup(
              dividerIndent: 72,
              children: [
                InkWell(
                  onTap: () => context.push('/names-of-allah'),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: c.goldSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            color: c.gold,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'أسماء الله الحسنى الـ ٩٩',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                'معنى كل اسم جليل مع دعاء عملي تدعو الله به',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium,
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
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: c.accentSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.menu_book_rounded,
                            color: c.accent,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الأربعون النووية وأحاديث السكينة',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                'أحاديث صحيحة موثقة بشرح وجيز يلامس الحياة',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium,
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
    );
  }
}
