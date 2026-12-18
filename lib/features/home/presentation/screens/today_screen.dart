import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/services/time_context_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/dawn_atmosphere.dart';
import '../../../../core/widgets/share_card_sheet.dart';
import '../../../../core/widgets/verified_source_badge.dart';

/// Tab 1: «اليوم» (Context-Aware Smart Spiritual Sanctuary).
/// Adapts dynamically to Fajr/Morning, Midday, Asr/Evening, Night/Qiyam, Friday,
/// Hijri Seasons (Ramadan, Dhul-Hijjah, White Days), and Senior Comfort Mode.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isScrolled = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final scrolled = _scrollController.hasClients && _scrollController.offset > 56;
    if (scrolled != _isScrolled) {
      setState(() => _isScrolled = scrolled);
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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

    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            // ── SCROLLABLE CONTENT ──
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.s24,
                    topInset + 82, // Breathing space below pinned header
                    AppSpacing.s24,
                    124, // Generous bottom room above floating liquid orb bar
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── ABOVE THE FOLD: Dawn Serenity Sanctuary ──
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - topInset - 206)
                              .clamp(420, 820),
                        ),
                        child: IntrinsicHeight(
                          child: Column(
                            children: [
                              const Spacer(flex: 2),

                              // 1. Live Celestial Prayer Arc + 5-Prayer Timeline
                              DawnReveal(
                                delayMs: 90,
                                offsetY: 16,
                                child: _CelestialPrayerHero(
                                  ctx: ctx,
                                  palette: c,
                                  onTap: () => context.push('/prayer-qibla'),
                                ),
                              ),
                              const Spacer(flex: 2),

                              // 2. Illuminated Framed Sacred Verse
                              DawnReveal(
                                delayMs: 180,
                                offsetY: 14,
                                child: _buildIlluminatedVerse(
                                  context,
                                  ayahOfDay,
                                  c,
                                ),
                              ),
                              const Spacer(flex: 2),

                              // 3. Elevated Frosted Continue Reading Card
                              DawnReveal(
                                delayMs: 260,
                                offsetY: 18,
                                child: _buildSmartResumeCard(
                                  context,
                                  ref,
                                  settings,
                                  ribbon,
                                  c,
                                ),
                              ),
                              const SizedBox(height: 24),

                              // 4. 4 Circular Quick Actions (الأذكار • السبحة • الإذاعة • معايا دقيقة)
                              DawnReveal(
                                delayMs: 340,
                                offsetY: 18,
                                child: _buildDawnCircularRow(context, c),
                              ),
                              const Spacer(flex: 1),
                            ],
                          ),
                        ),
                      ),

                      // ── BELOW THE FOLD: Calm Daily Reflections ──
                      if (ctx.seasonalBannerTitle != null) ...[
                        _buildSeasonalBanner(context, ctx, c),
                        const SizedBox(height: AppSpacing.s16),
                      ],
                      if (ctx.isBlessedResponseTime &&
                          prayingForList.isNotEmpty) ...[
                        _buildBlessedResponseCard(
                          context,
                          ctx.blessedTimeReasonAr,
                          prayingForList
                              .map((e) => e.personName)
                              .take(4)
                              .toList(),
                          c,
                        ),
                        const SizedBox(height: AppSpacing.s16),
                      ],
                      _buildQuickMomentsRow(context, c),
                      const SizedBox(height: AppSpacing.s32),
                      Text(
                        'إشراقة اليوم',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      _buildAyahOfTheDayCard(context, ayahOfDay, c),
                      const SizedBox(height: AppSpacing.s16),
                      _buildDailyHadithCard(context, dailyHadith, c),
                    ],
                  ),
                );
              },
            ),

            // ── PINNED MORPHING STICKY HEADER ──
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _buildStickyMorphHeader(
                context,
                ctx,
                settings,
                c,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStickyMorphHeader(
    BuildContext context,
    SpiritualContextSnapshot ctx,
    AppSettingsState settings,
    TarteelPalette c,
  ) {
    final topInset = MediaQuery.paddingOf(context).top;
    final themeIcon = switch (settings.themePreset) {
      TarteelThemePreset.deepOled => Icons.dark_mode_rounded,
      TarteelThemePreset.emeraldNight => Icons.eco_rounded,
      TarteelThemePreset.sepiaPaper => Icons.palette_outlined,
      TarteelThemePreset.warmCream => Icons.light_mode_rounded,
    };

    final p = ctx.prayers;
    final hours = p.timeUntilNextPrayer.inHours;
    final mins = p.timeUntilNextPrayer.inMinutes.remainder(60).abs();
    final compactCountdown = hours > 0
        ? '${ArabicNormalizer.toArabicDigits(hours)} س ${ArabicNormalizer.toArabicDigits(mins)} د'
        : '${ArabicNormalizer.toArabicDigits(mins)} د';

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: _isScrolled ? 20 : 0,
          sigmaY: _isScrolled ? 20 : 0,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: _isScrolled
                ? (c.isDark
                      ? c.background.withValues(alpha: 0.82)
                      : c.surface.withValues(alpha: 0.92))
                : Colors.transparent,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s24,
                  topInset + (_isScrolled ? 8 : 12),
                  AppSpacing.s24,
                  _isScrolled ? 10 : 4,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Brand + Hijri (collapses smoothly on scroll)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 260),
                          style: TextStyle(
                            fontFamily: 'ScheherazadeNew',
                            fontSize: _isScrolled ? 24 : 28,
                            fontWeight: FontWeight.w700,
                            color: c.gold,
                            height: 1.3,
                          ),
                          child: const Text('تَرتيل'),
                        ),
                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 240),
                          crossFadeState: _isScrolled
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          firstChild: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              ctx.hijriFormattedAr,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: c.textSecondary,
                                    fontSize: 12,
                                    height: 1.2,
                                  ),
                            ),
                          ),
                          secondChild: const SizedBox.shrink(),
                        ),
                      ],
                    ),

                    const Spacer(),

                    // Morphing Right/End Slot: City pill at top -> Live Prayer & Quick Resume when scrolled
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      transitionBuilder: (child, anim) => SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, -0.3),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                          parent: anim,
                          curve: Curves.easeOutCubic,
                        )),
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: _isScrolled
                          ? Row(
                              key: const ValueKey('scrolled_actions'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => context.push('/prayer-qibla'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.goldSoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.schedule_rounded,
                                          size: 14,
                                          color: c.gold,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          '${p.nextPrayerNameAr} • $compactCountdown',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: c.gold,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 11.5,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Tooltip(
                                  message: 'واصل القراءة',
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => context.push('/quran/resume'),
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: c.goldSoft,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        Icons.menu_book_rounded,
                                        size: 17,
                                        color: c.gold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : InkWell(
                              key: const ValueKey('top_city'),
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.pillRadius),
                              onTap: () => context.push('/prayer-qibla'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: c.isDark
                                      ? Colors.white.withValues(alpha: 0.06)
                                      : c.surface,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.pillRadius,
                                  ),
                                  border: Border.all(
                                    color: c.isDark
                                        ? Colors.white.withValues(alpha: 0.12)
                                        : c.borderSubtle,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      settings.cityNameAr,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: c.textBody,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.location_on_rounded,
                                      color: c.gold,
                                      size: 15,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),

                    const SizedBox(width: 6),

                    // Theme Switcher Button
                    Tooltip(
                      message: 'تبديل المظهر (${settings.themePreset.labelAr})',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          final presets = TarteelThemePreset.values;
                          final next = presets[
                              (settings.themePreset.index + 1) %
                                  presets.length];
                          ref
                              .read(appSettingsProvider.notifier)
                              .setThemePreset(next);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          width: _isScrolled ? 34 : 38,
                          height: _isScrolled ? 34 : 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              _isScrolled ? 12 : 999,
                            ),
                            color: c.isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : c.surface,
                            border: Border.all(
                              color: c.isDark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : c.borderSubtle,
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 280),
                            transitionBuilder: (child, anim) =>
                                RotationTransition(
                                  turns: Tween<double>(begin: 0.85, end: 1.0)
                                      .animate(anim),
                                  child: FadeTransition(
                                    opacity: anim,
                                    child: child,
                                  ),
                                ),
                            child: Icon(
                              themeIcon,
                              key: ValueKey(settings.themePreset),
                              size: _isScrolled ? 16 : 18,
                              color: c.gold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Animated golden horizon hairline that sweeps out from center on scroll
              AnimatedContainer(
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                height: 1.2,
                width: _isScrolled ? MediaQuery.sizeOf(context).width : 0,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      c.gold.withValues(alpha: 0.55),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIlluminatedVerse(
    BuildContext context,
    dynamic ayahOfDay,
    TarteelPalette c,
  ) {
    final verseText = (ayahOfDay.textUthmani as String).length <= 85
        ? ayahOfDay.textUthmani as String
        : 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ';
    final refLabel =
        'سورة ${ayahOfDay.surahNameAr ?? ''} • آية ${ArabicNormalizer.toArabicDigits(ayahOfDay.ayahNumber)}';

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => ShareCardSheet.show(
        context,
        headerLabel: 'إشراقة وتدبر',
        mainArabicText: '﴿$verseText﴾',
        sourceLabel: refLabel,
        reflectionOrTranslation: ayahOfDay.tafsirMuyassar as String?,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Column(
          children: [
            Container(
              height: 1,
              width: 140,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    c.gold.withValues(alpha: 0.45),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const DawnVerseOrnament(size: 15),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    verseText,
                    textAlign: TextAlign.center,
                    style: AppTypography.quranTextStyle(
                      c,
                      fontSize: 21,
                      height: 1.85,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const DawnVerseOrnament(size: 15),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              height: 1,
              width: 140,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    c.gold.withValues(alpha: 0.45),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDawnCircularRow(BuildContext context, TarteelPalette c) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        DawnCircularAction(
          icon: Icons.volunteer_activism_outlined,
          label: 'الأذكار',
          onTap: () => context.go('/adhkar'),
        ),
        DawnCircularAction(
          icon: Icons.grain_rounded,
          label: 'السبحة',
          onTap: () => context.push('/tasbih'),
        ),
        DawnCircularAction(
          icon: Icons.podcasts_rounded,
          label: 'الإذاعة',
          onTap: () => context.push('/radio'),
        ),
        DawnCircularAction(
          icon: Icons.self_improvement_rounded,
          label: 'دقيقة سكينة',
          onTap: () => context.push('/micro-worship'),
        ),
      ],
    );
  }

  Widget _buildQuickMomentsRow(BuildContext context, TarteelPalette c) {
    return Row(
      children: [
        Expanded(
          child: CalmCard(
            padding: const EdgeInsets.all(AppSpacing.s16),
            onTap: () => context.push('/micro-worship'),
            child: Row(
              children: [
                Icon(Icons.self_improvement_rounded, color: c.gold, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'معايا دقيقة',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: CalmCard(
            padding: const EdgeInsets.all(AppSpacing.s16),
            onTap: () => context.push('/mood-duas'),
            child: Row(
              children: [
                Icon(Icons.favorite_border_rounded, color: c.gold, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'كيف تشعر الآن؟',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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

    final progress = (pageNum / 604).clamp(0.02, 1.0);
    final pct = ((pageNum / 604) * 100).round().clamp(1, 100);

    return CalmCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: 14,
      ),
      borderRadius: 20,
      borderColor: c.gold.withValues(alpha: 0.28),
      onTap: () =>
          context.push('/quran/read?surah=$surahId&page=$pageNum&ayah=$ayahNum'),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 40,
            decoration: BoxDecoration(
              color: c.gold,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.goldSoft,
            ),
            child: Icon(Icons.menu_book_rounded, color: c.gold, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'واصل القراءة',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: c.gold,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const Spacer(),
                    Text(
                      '${ArabicNormalizer.toArabicDigits(pct)}٪',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: c.gold,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
                Text(
                  '$label • ص ${ArabicNormalizer.toArabicDigits(pageNum)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, val, _) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: val,
                        minHeight: 3.5,
                        backgroundColor: c.borderSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(c.gold),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            color: c.textSecondary,
            size: 20,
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
      backgroundColor: Colors.transparent,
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

/// Captivating Animated Celestial Prayer Arc + Live 5-Prayer Timeline Strip.
class _CelestialPrayerHero extends StatefulWidget {
  final SpiritualContextSnapshot ctx;
  final TarteelPalette palette;
  final VoidCallback onTap;

  const _CelestialPrayerHero({
    required this.ctx,
    required this.palette,
    required this.onTap,
  });

  @override
  State<_CelestialPrayerHero> createState() => _CelestialPrayerHeroState();
}

class _CelestialPrayerHeroState extends State<_CelestialPrayerHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Timer? _tickTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Widget _animatedUnitPill(
    BuildContext context,
    String value,
    String unit,
    TarteelPalette c,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.isDark
            ? Colors.white.withValues(alpha: 0.08)
            : c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: c.isDark
              ? Colors.white.withValues(alpha: 0.14)
              : c.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, anim) => SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.35),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Text(
              value,
              key: ValueKey(value),
              style: TextStyle(
                fontFamily: AppTypography.uiFont,
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 3),
          Text(
            unit,
            style: TextStyle(
              fontFamily: AppTypography.uiFont,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: c.gold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.palette;
    final p = widget.ctx.prayers;
    final now = _now;

    final remaining = p.nextPrayerTime.difference(now);
    final safeRemaining =
        remaining.isNegative ? Duration.zero : remaining;
    final hours = safeRemaining.inHours;
    final mins = safeRemaining.inMinutes.remainder(60);
    final secs = safeRemaining.inSeconds.remainder(60);

    final hStr = ArabicNormalizer.toArabicDigits(hours.toString().padLeft(2, '0'));
    final mStr = ArabicNormalizer.toArabicDigits(mins.toString().padLeft(2, '0'));
    final sStr = ArabicNormalizer.toArabicDigits(secs.toString().padLeft(2, '0'));

    final nextFormatted = ArabicNormalizer.toArabicDigits(
      DateFormat('hh:mm a').format(p.nextPrayerTime),
    );

    // Day arc progress from Fajr (0.0) to Isha (1.0)
    final totalDaySecs = p.isha.difference(p.fajr).inSeconds.clamp(1, 86400);
    final elapsedSecs = now.difference(p.fajr).inSeconds;
    final arcProgress = (elapsedSecs / totalDaySecs).clamp(0.06, 0.94);

    final fivePrayers = [
      ('الفجر', p.fajr),
      ('الظهر', p.dhuhr),
      ('العصر', p.asr),
      ('المغرب', p.maghrib),
      ('العشاء', p.isha),
    ];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: Column(
        children: [
          // Celestial Horizon Arc with animated glowing orb
          SizedBox(
            height: 132,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.06, end: arcProgress),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, animProgress, _) {
                    return AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, _) {
                        return CustomPaint(
                          size: const Size(295, 118),
                          painter: _CelestialArcPainter(
                            progress: animProgress,
                            pulse: _pulseController.value,
                            gold: c.gold,
                            trackColor: c.isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : c.borderSubtle,
                          ),
                        );
                      },
                    );
                  },
                ),
                // Live Animated Prayer Countdown centered inside the arc
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedBuilder(
                            animation: _pulseController,
                            builder: (_, _) => Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: c.gold.withValues(
                                  alpha: 0.5 + (_pulseController.value * 0.5),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: c.gold.withValues(alpha: 0.55),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${p.nextPrayerNameAr} • $nextFormatted',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: c.gold,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hours > 0) ...[
                            _animatedUnitPill(context, hStr, 'س', c),
                            const SizedBox(width: 6),
                          ],
                          _animatedUnitPill(context, mStr, 'د', c),
                          const SizedBox(width: 6),
                          _animatedUnitPill(context, sStr, 'ث', c),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Mini 5-Prayer Timeline Pills
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: fivePrayers.map((entry) {
              final name = entry.$1;
              final time = entry.$2;
              final isNext = p.nextPrayerNameAr.contains(name);
              final passed = time.isBefore(now) && !isNext;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isNext ? c.goldSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  border: isNext
                      ? Border.all(color: c.gold.withValues(alpha: 0.45))
                      : null,
                ),
                child: Text(
                  name,
                  style: TextStyle(
                    fontFamily: AppTypography.uiFont,
                    fontSize: 12,
                    fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
                    color: isNext
                        ? c.gold
                        : (passed
                              ? c.textSecondary.withValues(alpha: 0.45)
                              : c.textSecondary),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _CelestialArcPainter extends CustomPainter {
  final double progress;
  final double pulse;
  final Color gold;
  final Color trackColor;

  const _CelestialArcPainter({
    required this.progress,
    required this.pulse,
    required this.gold,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.96);
    final radius = size.width * 0.45;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle dashed/thin background arc
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    // Illuminated golden elapsed arc
    final activePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          gold.withValues(alpha: 0.18),
          gold.withValues(alpha: 0.9),
        ],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi * progress, false, activePaint);

    // Glowing celestial orb at current time along the arc
    final angle = math.pi + (math.pi * progress);
    final orb = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );

    canvas.drawCircle(
      orb,
      10 + (pulse * 5),
      Paint()
        ..color = gold.withValues(alpha: 0.22 + (pulse * 0.14))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(orb, 4.5, Paint()..color = gold);
    canvas.drawCircle(
      orb,
      2.0,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _CelestialArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.pulse != pulse ||
      oldDelegate.gold != gold;
}
