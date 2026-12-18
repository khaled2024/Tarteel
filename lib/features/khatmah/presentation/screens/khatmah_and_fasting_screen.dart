import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/database/user_database.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';

/// Houses:
/// 1) Anti-Guilt Adaptive Khatmah (الختمة المرنة بدون تأنيب ضمير)
/// 2) Calm Spiritual Heatmap (خريطة الروحانيات الهادئة)
/// 3) Sunnah Fasting & Ramadan Qadaa Tracker (متتبع صيام التطوع وقضاء الصيام)
class KhatmahAndFastingScreen extends ConsumerWidget {
  const KhatmahAndFastingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final userDb = ref.watch(userDatabaseProvider);
    final settings = ref.watch(appSettingsProvider);
    ref.watch(userDataRevisionProvider);

    final now = DateTime.now();
    final todayKey = UserDatabase.formatDateKey(now);
    final activeKhatmah = userDb.getActiveKhatmah();
    final heatmap = userDb.getSpiritualHeatmap(days: 35);
    final fastedToday = userDb.isDateFasted(todayKey);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الختمة المرنة، الصيام، والخريطة'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s24),
          children: [
            // 1. Anti-Guilt Adaptive Khatmah
            Text(
              'الختمة المرنة (بدون عقاب أو تأنيب)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),
            if (activeKhatmah == null)
              CalmCard(
                padding: const EdgeInsets.all(AppSpacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ابدأ ختمة قرآنية تتكيف مع ظروف يومك',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'إذا فاتك يوم لن نُصفّر تقدمك ولن ترى تنبيهات حمراء مزعجة؛ نُعيد توزيع الصفحات بهدوء تام.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final days in [15, 30, 60])
                          FilledButton.tonal(
                            onPressed: () {
                              userDb.startOrResetKhatmah(targetDays: days);
                              ref
                                  .read(userDataRevisionProvider.notifier)
                                  .bump();
                            },
                            child: Text(
                              'ختمة ${ArabicNormalizer.toArabicDigits(days)} يوماً',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              )
            else
              CalmCard(
                padding: const EdgeInsets.all(AppSpacing.s24),
                borderColor: c.gold.withValues(alpha: 0.45),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeKhatmah.title,
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              Text(
                                'الصفحة الحالية: ${ArabicNormalizer.toArabicDigits(activeKhatmah.currentPage.clamp(1, 604))} من ٦٠٤',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 56,
                          height: 56,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: activeKhatmah.progress,
                                strokeWidth: 5,
                                backgroundColor: c.surfaceElevated,
                                color: c.accent,
                              ),
                              Text(
                                '${ArabicNormalizer.toArabicDigits((activeKhatmah.progress * 100).round())}%',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        ArabicNormalizer.toArabicDigits(
                          activeKhatmah.calmGuidanceMessage(now),
                        ),
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: c.textPrimary,
                            ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: () => context.push(
                            '/quran/read?page=${activeKhatmah.currentPage.clamp(1, 604)}',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: c.accent,
                            foregroundColor: c.onAccent,
                          ),
                          icon: const Icon(Icons.menu_book_rounded, size: 18),
                          label: const Text('واصل قراءة الورد'),
                        ),
                        OutlinedButton(
                          onPressed: () {
                            userDb.extendKhatmahDays(activeKhatmah.id, 5);
                            ref.read(userDataRevisionProvider.notifier).bump();
                          },
                          child: const Text('تمديد مريح (+٥ أيام)'),
                        ),
                        TextButton(
                          onPressed: () {
                            userDb.startOrResetKhatmah(targetDays: 30);
                            ref.read(userDataRevisionProvider.notifier).bump();
                          },
                          child: const Text('بدء ختمة جديدة'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            const SizedBox(height: AppSpacing.s24),

            // 2. Calm Spiritual Heatmap (Last 35 days)
            Text(
              'خريطة الروحانيات الهادئة (آخر ٣٥ يوماً)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),
            CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'نظرة دافئة غير تنافسية لمداومتك على القرآن والأذكار وجلسات السكينة.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(35, (i) {
                      final day = now.subtract(Duration(days: 34 - i));
                      final key = UserDatabase.formatDateKey(day);
                      final level = heatmap[key]?.intensityLevel ?? 0;
                      final tileColor = switch (level) {
                        0 => c.surfaceElevated,
                        1 => c.accent.withValues(alpha: 0.25),
                        2 => c.accent.withValues(alpha: 0.48),
                        3 => c.accent.withValues(alpha: 0.72),
                        _ => c.accent,
                      };
                      return Tooltip(
                        message: key,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: tileColor,
                            borderRadius: BorderRadius.circular(8),
                            border: key == todayKey
                                ? Border.all(color: c.gold, width: 1.6)
                                : null,
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.s24),

            // 3. Sunnah Fasting & Ramadan Qadaa Tracker
            Text(
              'صيام التطوع ومتابعة قضاء رمضان',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),
            CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('صمتُ هذا اليوم بفضل الله'),
                    subtitle: const Text(
                      'الاثنين والخميس • الأيام البيض (١٣-١٥ هجري) • نفل',
                    ),
                    value: fastedToday,
                    onChanged: (_) {
                      userDb.toggleFastingDay(dateKey: todayKey);
                      ref.read(userDataRevisionProvider.notifier).bump();
                    },
                  ),
                  Divider(color: c.borderSubtle),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'أيام قضاء رمضان المتبقية',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            Text(
                              'اضغط (-) كلما أتممت قضاء يوم',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: settings.qadaaRemainingDays > 0
                            ? () => ref
                                  .read(appSettingsProvider.notifier)
                                  .setQadaaRemainingDays(
                                    settings.qadaaRemainingDays - 1,
                                  )
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          ArabicNormalizer.toArabicDigits(
                            settings.qadaaRemainingDays,
                          ),
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: () => ref
                            .read(appSettingsProvider.notifier)
                            .setQadaaRemainingDays(
                              settings.qadaaRemainingDays + 1,
                            ),
                        icon: const Icon(Icons.add_rounded),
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
