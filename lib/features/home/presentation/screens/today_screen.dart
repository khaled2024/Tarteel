import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/services/time_context_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/share_card_sheet.dart';
import '../../../../core/widgets/tarteel_brand_mark.dart';
import '../../../../core/widgets/verified_source_badge.dart';

/// Tab 1: «اليوم» (Context-Aware Smart Spiritual Sanctuary).
/// Adapts dynamically to Fajr/Morning, Midday, Asr/Evening, Night/Qiyam, Friday,
/// Hijri Seasons (Ramadan, Dhul-Hijjah, White Days), and Senior Comfort Mode.
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final ctx = ref.watch(spiritualContextProvider);
    final contentDb = ref.watch(contentDatabaseProvider);
    final userDb = ref.watch(userDatabaseProvider);
    ref.watch(userDataRevisionProvider);

    final c = context.colors;

    if (settings.isSeniorMode) {
      return _SeniorComfortHome(settings: settings);
    }

    final ayahOfDay = contentDb.getAyahOfTheDay(ctx.now);
    final dailyHadith = contentDb.getDailyHadith(ctx.now);
    final ribbon = userDb.getRibbonBookmark();
    final prayingForList = userDb
        .getPrayingForPeople()
        .where((p) => p.remindInBestTimes)
        .toList(growable: false);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24,
                AppSpacing.s16,
                AppSpacing.s24,
                AppSpacing.s32,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // 1. Calm Header (Brand Mark + Hijri Date + Theme Switch)
                  _buildHeader(context, ref, ctx, settings, c),
                  const SizedBox(height: AppSpacing.s12),

                  // 2. Quiet Inline Prayer & Qibla Pill
                  _buildPrayerStrip(context, ctx, settings, c),
                  const SizedBox(height: AppSpacing.s24),

                  // 3. Auto Seasonal / Sunnah Notice (if active)
                  if (ctx.seasonalBannerTitle != null) ...[
                    _buildSeasonalBanner(context, ctx, c),
                    const SizedBox(height: AppSpacing.s16),
                  ],

                  // 4. Dynamic Context-Aware Hero Card
                  _buildContextHeroCard(context, ctx, c),
                  const SizedBox(height: AppSpacing.s16),

                  // 5. Blessed Response Time ("دعاء بظهر الغيب") if active
                  if (ctx.isBlessedResponseTime && prayingForList.isNotEmpty) ...[
                    _buildBlessedResponseCard(
                      context,
                      ctx.blessedTimeReasonAr,
                      prayingForList.map((e) => e.personName).take(4).toList(),
                      c,
                    ),
                    const SizedBox(height: AppSpacing.s16),
                  ],

                  // 6. Smart Resume Card ("واصل من حيث توقفت")
                  _buildSmartResumeCard(context, ref, settings, ribbon, c),
                  const SizedBox(height: AppSpacing.s32),

                  // 7. Thumb-Zone Quick Actions (4 Calm Tiles)
                  Text(
                    'وصول روحاني سريع',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  _buildQuickActionsGrid(context, c),
                  const SizedBox(height: AppSpacing.s32),

                  // 8. Daily Reflection (Ayah + Hadith)
                  Text(
                    'إشراقة اليوم',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  _buildAyahOfTheDayCard(context, ayahOfDay, c),
                  const SizedBox(height: AppSpacing.s16),
                  _buildDailyHadithCard(context, dailyHadith, c),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    SpiritualContextSnapshot ctx,
    AppSettingsState settings,
    TarteelPalette c,
  ) {
    return Row(
      children: [
        const TarteelBrandMark(size: 44),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ترتيل',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                ctx.hijriFormattedAr,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: c.gold,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'تبديل مظهر القراءة (${settings.themePreset.labelAr})',
          style: IconButton.styleFrom(
            backgroundColor: c.surface,
            foregroundColor: c.textPrimary,
          ),
          onPressed: () {
            final presets = TarteelThemePreset.values;
            final next =
                presets[(settings.themePreset.index + 1) % presets.length];
            ref.read(appSettingsProvider.notifier).setThemePreset(next);
          },
          icon: Icon(
            settings.themePreset == TarteelThemePreset.deepOled
                ? Icons.dark_mode_rounded
                : (settings.themePreset == TarteelThemePreset.sepiaPaper
                      ? Icons.menu_book_rounded
                      : Icons.light_mode_rounded),
            size: 20,
          ),
        ),
      ],
    );
  }

  Widget _buildPrayerStrip(
    BuildContext context,
    SpiritualContextSnapshot ctx,
    AppSettingsState settings,
    TarteelPalette c,
  ) {
    final p = ctx.prayers;
    final hours = p.timeUntilNextPrayer.inHours;
    final mins = p.timeUntilNextPrayer.inMinutes.remainder(60).abs();
    final countdown = hours > 0
        ? 'بعد ${ArabicNormalizer.toArabicDigits(hours)} س و ${ArabicNormalizer.toArabicDigits(mins)} د'
        : 'بعد ${ArabicNormalizer.toArabicDigits(mins)} دقيقة';
    final nextFormatted = ArabicNormalizer.toArabicDigits(
      DateFormat('hh:mm a').format(p.nextPrayerTime),
    );

    return InkWell(
      onTap: () => context.push('/prayer-qibla'),
      borderRadius: BorderRadius.circular(AppSpacing.innerRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: c.surfaceElevated.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(AppSpacing.innerRadius),
        ),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, color: c.accent, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${p.nextPrayerNameAr} • $nextFormatted ($countdown)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 13.5,
                    ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              settings.cityNameAr,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.explore_outlined,
              color: c.gold,
              size: 17,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeasonalBanner(
    BuildContext context,
    SpiritualContextSnapshot ctx,
    TarteelPalette c,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: c.goldSoft,
        borderRadius: BorderRadius.circular(AppSpacing.innerRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, color: c.gold, size: 20),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ctx.seasonalBannerTitle!,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: c.textPrimary,
                      ),
                ),
                if (ctx.seasonalBannerSubtitle != null)
                  Text(
                    ctx.seasonalBannerSubtitle!,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContextHeroCard(
    BuildContext context,
    SpiritualContextSnapshot ctx,
    TarteelPalette c,
  ) {
    return CalmCard(
      padding: const EdgeInsets.all(AppSpacing.s24),
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFF18453B),
          Color(0xFF0E2923),
        ],
      ),
      borderColor: const Color(0xFFD8B37B).withValues(alpha: 0.30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD8B37B).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                ),
                child: Text(
                  ctx.heroGreeting,
                  style: const TextStyle(
                    fontFamily: AppTypography.uiFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFE5C48F),
                  ),
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.nights_stay_rounded,
                color: Color(0xFFE5C48F),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s16),
          Text(
            ctx.heroTitle,
            style: const TextStyle(
              fontFamily: AppTypography.uiFont,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.35,
              color: Color(0xFFF7F2E8),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            ctx.heroSubtitle,
            style: const TextStyle(
              fontFamily: AppTypography.uiFont,
              fontSize: 14,
              height: 1.6,
              color: Color(0xFFC2D6CE),
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () => context.push(ctx.heroTargetRoute),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFD8B37B),
                  foregroundColor: const Color(0xFF0E241F),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: Text(
                  ctx.heroActionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (ctx.secondaryActionLabel != null &&
                  ctx.secondaryTargetRoute != null)
                OutlinedButton(
                  onPressed: () => context.push(ctx.secondaryTargetRoute!),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFF7F2E8),
                    side: BorderSide(
                      color: const Color(0xFFF7F2E8).withValues(alpha: 0.30),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  child: Text(ctx.secondaryActionLabel!),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBlessedResponseCard(
    BuildContext context,
    String reason,
    List<String> names,
    TarteelPalette c,
  ) {
    return CalmCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      onTap: () => context.push('/sanctuary'),
      borderColor: c.gold.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.volunteer_activism_rounded, color: c.gold, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تذكير دعاء بظهر الغيب',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: c.gold,
                      ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textSecondary),
            ],
          ),
          const SizedBox(height: 6),
          Text(reason, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: names
                .map(
                  (n) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: c.goldSoft,
                      borderRadius: BorderRadius.circular(AppSpacing.pillRadius),
                    ),
                    child: Text(
                      n,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: c.textPrimary,
                          ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartResumeCard(
    BuildContext context,
    WidgetRef ref,
    AppSettingsState settings,
    dynamic ribbon,
    TarteelPalette c,
  ) {
    final surahId = ribbon?.surahId as int? ?? settings.lastReadSurahId;
    final ayahNum = ribbon?.ayahNumber as int? ?? settings.lastReadAyahNumber;
    final pageNum = ribbon?.pageNumber as int? ?? settings.lastReadPage;
    final label = (ribbon?.label as String?)?.isNotEmpty == true
        ? ribbon.label as String
        : 'سورة ${settings.lastReadSurahName}';

    return CalmCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s24,
        vertical: AppSpacing.s16,
      ),
      showShadow: false,
      onTap: () =>
          context.push('/quran/read?surah=$surahId&page=$pageNum&ayah=$ayahNum'),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.bookmark_rounded,
              color: c.gold,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'واصل من حيث توقفت',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.gold,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'الصفحة ${ArabicNormalizer.toArabicDigits(pageNum)} • الآية ${ArabicNormalizer.toArabicDigits(ayahNum)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'استماع للتلاوة من هنا',
            style: IconButton.styleFrom(
              backgroundColor: c.accentSoft,
              foregroundColor: c.accent,
            ),
            onPressed: () {
              final surah =
                  ref.read(contentDatabaseProvider).getSurahById(surahId);
              ref.read(audioControllerProvider.notifier).playAyah(
                    surahId: surahId,
                    surahName: surah.nameAr,
                    ayahNumber: ayahNum,
                  );
            },
            icon: const Icon(Icons.play_arrow_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid(BuildContext context, TarteelPalette c) {
    final actions = [
      (
        title: 'معايا دقيقة',
        subtitle: 'جلسة سكينة ٦٠ ثانية',
        icon: Icons.self_improvement_rounded,
        route: '/micro-worship',
        tint: c.accent,
      ),
      (
        title: 'كيف تشعر الآن؟',
        subtitle: 'آية ودعاء لحالك',
        icon: Icons.favorite_outline_rounded,
        route: '/mood-duas',
        tint: c.gold,
      ),
      (
        title: 'السبحة الهادئة',
        subtitle: 'عدّ باللمس بدون شاشة',
        icon: Icons.touch_app_rounded,
        route: '/tasbih',
        tint: c.accent,
      ),
      (
        title: 'إذاعة القرآن',
        subtitle: 'تراتيل مباشرة ٢٤ ساعة',
        icon: Icons.radio_rounded,
        route: '/radio',
        tint: c.gold,
      ),
    ];

    return Column(
      children: [
        for (var rowStart = 0; rowStart < actions.length; rowStart += 2) ...[
          if (rowStart > 0) const SizedBox(height: AppSpacing.s12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var col = 0; col < 2; col++) ...[
                  if (col > 0) const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: rowStart + col < actions.length
                        ? _buildQuickActionTile(
                            context,
                            item: actions[rowStart + col],
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuickActionTile(
    BuildContext context, {
    required ({
      String title,
      String subtitle,
      IconData icon,
      String route,
      Color tint,
    }) item,
  }) {
    return CalmCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      showShadow: false,
      onTap: () => context.push(item.route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: item.tint.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: item.tint, size: 20),
          ),
          const SizedBox(height: AppSpacing.s12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 2),
              Text(
                item.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAyahOfTheDayCard(
    BuildContext context,
    dynamic ayah,
    TarteelPalette c,
  ) {
    final refLabel =
        'سورة ${ayah.surahNameAr ?? ''} • آية ${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)}';
    return CalmCard(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_stories_rounded, color: c.accent, size: 18),
              const SizedBox(width: 8),
              Text(
                'آية اليوم للتدبر',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: c.accent,
                    ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'مشاركة كبطاقة',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  ShareCardSheet.show(
                    context,
                    headerLabel: 'آية وتدبر',
                    mainArabicText: '﴿${ayah.textUthmani}﴾',
                    sourceLabel: refLabel,
                    reflectionOrTranslation: ayah.tafsirMuyassar,
                  );
                },
                icon: Icon(
                  Icons.ios_share_rounded,
                  size: 18,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            '﴿${ayah.textUthmani}﴾',
            textAlign: TextAlign.center,
            style: AppTypography.quranTextStyle(c, fontSize: 24),
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            ayah.tafsirMuyassar,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.s12),
          Align(
            alignment: Alignment.centerRight,
            child: VerifiedSourceBadge(
              source: refLabel,
              virtue: ayah.tafsirMuyassar,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyHadithCard(
    BuildContext context,
    dynamic hadith,
    TarteelPalette c,
  ) {
    return CalmCard(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: c.gold, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'حديث اليوم • ${hadith.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              IconButton(
                tooltip: 'مشاركة الحديث',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  ShareCardSheet.show(
                    context,
                    headerLabel: 'هدي نبوي شريف',
                    mainArabicText: hadith.textAr,
                    sourceLabel: hadith.source,
                    reflectionOrTranslation: hadith.briefExplanation,
                  );
                },
                icon: Icon(
                  Icons.ios_share_rounded,
                  size: 18,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            hadith.textAr,
            style: AppTypography.dhikrTextStyle(c, fontSize: 20),
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            hadith.briefExplanation,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Align(
            alignment: Alignment.centerRight,
            child: VerifiedSourceBadge(
              source: hadith.source,
              virtue: hadith.briefExplanation,
            ),
          ),
        ],
      ),
    );
  }
}

/// Senior Comfort Mode Home (وضع كبار السن — خطوط كبيرة وتباين عالٍ وأزرار ضخمة).
class _SeniorComfortHome extends ConsumerWidget {
  final AppSettingsState settings;

  const _SeniorComfortHome({required this.settings});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('ترتيل • الوضع المريح'),
        actions: [
          TextButton.icon(
            onPressed: () =>
                ref.read(appSettingsProvider.notifier).toggleSeniorMode(false),
            icon: const Icon(Icons.tune_rounded),
            label: const Text('الوضع الكامل'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s24),
          children: [
            _bigSeniorButton(
              context,
              title: 'القرآن الكريم',
              subtitle:
                  'استكمال القراءة: سورة ${settings.lastReadSurahName} (ص ${ArabicNormalizer.toArabicDigits(settings.lastReadPage)})',
              icon: Icons.menu_book_rounded,
              color: c.accent,
              onTap: () => context.push(
                '/quran/read?surah=${settings.lastReadSurahId}&page=${settings.lastReadPage}',
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            _bigSeniorButton(
              context,
              title: 'أذكار الصباح',
              subtitle: 'خط كبير واضح مع العدّ بلمس الشاشة',
              icon: Icons.wb_sunny_rounded,
              color: c.gold,
              onTap: () => context.push('/adhkar/read/morning'),
            ),
            const SizedBox(height: AppSpacing.s16),
            _bigSeniorButton(
              context,
              title: 'أذكار المساء',
              subtitle: 'خط كبير واضح مع العدّ بلمس الشاشة',
              icon: Icons.nights_stay_rounded,
              color: c.accent,
              onTap: () => context.push('/adhkar/read/evening'),
            ),
            const SizedBox(height: AppSpacing.s16),
            _bigSeniorButton(
              context,
              title: 'السبحة الكبيرة',
              subtitle: 'المس في أي مكان على الشاشة للتسبيح',
              icon: Icons.touch_app_rounded,
              color: c.gold,
              onTap: () => context.push('/tasbih'),
            ),
            const SizedBox(height: AppSpacing.s16),
            _bigSeniorButton(
              context,
              title: 'إذاعة القرآن الكريم',
              subtitle: 'استماع مباشر لتلاوات خاشعة بضغطة واحدة',
              icon: Icons.radio_rounded,
              color: c.accent,
              onTap: () => context.push('/radio'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bigSeniorButton(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return CalmCard(
      padding: const EdgeInsets.all(AppSpacing.s24),
      onTap: onTap,
      borderColor: color.withValues(alpha: 0.45),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: color, size: 34),
          ),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded, color: color, size: 22),
        ],
      ),
    );
  }
}
