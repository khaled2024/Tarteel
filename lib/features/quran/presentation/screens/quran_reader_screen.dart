import 'dart:async';
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/database/models/content_models.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/share_card_sheet.dart';
import '../widgets/mushaf_page_frame.dart';
import '../widgets/reader_settings_sheet.dart';

/// Multi-Mode Realistic Quran Reader supporting 5 curated reading styles:
/// 1) Mushaf Page (المصحف الورقي — 604 realistic Madinah Mushaf pages)
/// 2) Continuous Surah (قراءة السورة متصلة مع معاني الكلمات والتمرير التلقائي)
/// 3) Ayah with Tafsir (آية وتفسيرها الميسر مباشرة)
/// 4) Focus Single Ayah (وضع آية واحدة للخشوع والتدبر)
/// 5) Hifz Silent Blur-Test (وضع الحفظ وإخفاء الآيات)
class QuranReaderScreen extends ConsumerStatefulWidget {
  final int? initialSurahId;
  final int? initialPage;
  final int? initialAyah;

  const QuranReaderScreen({
    super.key,
    this.initialSurahId,
    this.initialPage,
    this.initialAyah,
  });

  @override
  ConsumerState<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen>
    with SingleTickerProviderStateMixin {
  final Map<QuranReadingMode, PageController> _pageControllers = {};
  final Map<QuranReadingMode, ScrollController> _scrollControllers = {};

  int _currentPage = 1;
  int _verticalMushafAnchorPage = 1;
  bool _showChrome = true;
  int _focusAyahIndex = 0;
  int? _highlightedAyahId;
  final Set<int> _revealedAyahIds = <int>{};

  // Auto-scroll state (60/120fps VSync Ticker)
  Ticker? _autoScrollTicker;
  Duration _lastTickElapsed = Duration.zero;
  int _autoScrollSpeed = 0; // 0 = off, 1 = calm, 2 = medium, 3 = brisk

  late Map<int, SurahEntity> _surahMap;

  PageController _pageControllerFor(QuranReadingMode mode) {
    final existing = _pageControllers[mode];
    if (existing != null && existing.hasClients) {
      return existing;
    }
    existing?.dispose();
    final created = PageController(initialPage: _currentPage - 1);
    _pageControllers[mode] = created;
    return created;
  }

  ScrollController _scrollControllerFor(QuranReadingMode mode) {
    return _scrollControllers.putIfAbsent(mode, ScrollController.new);
  }

  @override
  void initState() {
    super.initState();
    _enableWakelock();

    final contentDb = ref.read(contentDatabaseProvider);
    _surahMap = {for (final s in contentDb.getAllSurahs()) s.id: s};

    int resolvedPage = widget.initialPage ?? 1;
    if (widget.initialPage == null && widget.initialSurahId != null) {
      if (widget.initialAyah != null) {
        final targetAyah = contentDb.getAyahBySurahAndNumber(
          widget.initialSurahId!,
          widget.initialAyah!,
        );
        resolvedPage =
            targetAyah?.pageNumber ??
            contentDb.getSurahById(widget.initialSurahId!).startPage;
        _highlightedAyahId = targetAyah?.id;
      } else {
        resolvedPage = contentDb.getSurahById(widget.initialSurahId!).startPage;
      }
    }
    _currentPage = resolvedPage.clamp(1, 604);
    _verticalMushafAnchorPage = _currentPage;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recordCurrentPageVisit(_currentPage);
    });
  }

  Future<void> _enableWakelock() async {
    try {
      await WakelockPlus.enable();
    } catch (_) {}
  }

  Future<void> _disableWakelock() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {}
  }

  @override
  void dispose() {
    _autoScrollTicker?.dispose();
    for (final pc in _pageControllers.values) {
      pc.dispose();
    }
    for (final sc in _scrollControllers.values) {
      sc.dispose();
    }
    _disableWakelock();
    super.dispose();
  }

  void _recordCurrentPageVisit(int page) {
    final contentDb = ref.read(contentDatabaseProvider);
    final ayahs = contentDb.getAyahsByPage(page);
    if (ayahs.isEmpty) return;
    final first = ayahs.first;
    final surah = contentDb.getSurahById(first.surahId);

    ref
        .read(appSettingsProvider.notifier)
        .saveLastReadingPosition(
          surahId: surah.id,
          surahName: surah.nameAr,
          ayahNumber: first.ayahNumber,
          pageNumber: page,
        );

    final userDb = ref.read(userDatabaseProvider);
    userDb.recordSpiritualActivity(pagesDelta: 1);
    final activeKhatmah = userDb.getActiveKhatmah();
    if (activeKhatmah != null && page >= activeKhatmah.currentPage) {
      userDb.updateKhatmahPage(activeKhatmah.id, page + 1);
    }
  }

  void _setAutoScrollSpeed(int speed) {
    _autoScrollSpeed = speed;
    if (speed <= 0) {
      _autoScrollTicker?.stop();
      _lastTickElapsed = Duration.zero;
      if (mounted) setState(() {});
      return;
    }

    _autoScrollTicker ??= createTicker(_onAutoScrollTick);
    _lastTickElapsed = Duration.zero;
    if (!_autoScrollTicker!.isActive) {
      _autoScrollTicker!.start();
    }
    if (mounted) setState(() {});
  }

  void _onAutoScrollTick(Duration elapsed) {
    if (_autoScrollSpeed <= 0) return;
    if (_lastTickElapsed == Duration.zero) {
      _lastTickElapsed = elapsed;
      return;
    }
    final dtSeconds = (elapsed - _lastTickElapsed).inMicroseconds / 1000000.0;
    _lastTickElapsed = elapsed;
    if (dtSeconds <= 0 || dtSeconds > 0.1) return;

    final mode = ref.read(appSettingsProvider).readingMode;
    final sc = _scrollControllers[mode];
    if (sc == null || sc.positions.length != 1) return;

    final maxExtent = sc.position.maxScrollExtent;
    if (maxExtent <= 0 || sc.offset >= maxExtent) return;

    final pxPerSecond = switch (_autoScrollSpeed) {
      1 => 22.0, // هادئ
      2 => 44.0, // متوسط
      _ => 76.0, // سريع
    };

    final next = (sc.offset + (pxPerSecond * dtSeconds)).clamp(0.0, maxExtent);
    sc.jumpTo(next);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final audioState = ref.watch(audioControllerProvider);
    final contentDb = ref.watch(contentDatabaseProvider);
    final userDb = ref.watch(userDatabaseProvider);
    ref.watch(userDataRevisionProvider);

    // Auto-follow the recited ayah ONLY when the reader is already on the
    // previous recited page; if they scrolled away, show the floating return pill instead.
    ref.listen<TarteelAudioState>(audioControllerProvider, (prev, next) {
      if (next.hasActiveSession &&
          next.currentSurahId != null &&
          next.currentAyahNumber != null &&
          (prev?.currentAyahNumber != next.currentAyahNumber ||
              prev?.currentSurahId != next.currentSurahId)) {
        final prevRecited =
            (prev?.currentSurahId != null && prev?.currentAyahNumber != null)
            ? contentDb.getAyahBySurahAndNumber(
                prev!.currentSurahId!,
                prev.currentAyahNumber!,
              )
            : null;
        final isFollowingCurrentPage =
            prevRecited == null || prevRecited.pageNumber == _currentPage;
        if (!isFollowingCurrentPage) return;

        final recited = contentDb.getAyahBySurahAndNumber(
          next.currentSurahId!,
          next.currentAyahNumber!,
        );
        if (recited != null && recited.pageNumber != _currentPage) {
          _jumpToPage(recited.pageNumber);
        }
      }
    });

    int? recitedPage;
    if (audioState.hasActiveSession &&
        audioState.mode != TarteelAudioMode.liveRadio &&
        audioState.currentSurahId != null) {
      if (audioState.currentAyahNumber != null) {
        recitedPage = contentDb
            .getAyahBySurahAndNumber(
              audioState.currentSurahId!,
              audioState.currentAyahNumber!,
            )
            ?.pageNumber;
      } else {
        recitedPage = _surahMap[audioState.currentSurahId!]?.startPage;
      }
    }

    final pageAyahs = contentDb.getAyahsByPage(_currentPage);
    final headerSurah = pageAyahs.isNotEmpty
        ? (_surahMap[pageAyahs.first.surahId] ?? contentDb.getSurahById(1))
        : contentDb.getSurahById(1);
    final juzNum = pageAyahs.isNotEmpty ? pageAyahs.first.juzNumber : 1;
    final ribbon = userDb.getRibbonBookmark();
    final isRibbonOnPage = ribbon?.pageNumber == _currentPage;

    int? recitingAyahId;
    if (audioState.hasActiveSession &&
        audioState.currentSurahId != null &&
        audioState.currentAyahNumber != null) {
      for (final a in pageAyahs) {
        if (a.surahId == audioState.currentSurahId &&
            a.ayahNumber == audioState.currentAyahNumber) {
          recitingAyahId = a.id;
          break;
        }
      }
    }

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Stack(
          children: [
            // Main Reading Canvas adapting to the active QuranReadingMode with calm transition
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => setState(() => _showChrome = !_showChrome),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final scale = Tween<double>(
                      begin: 0.985,
                      end: 1.0,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(scale: scale, child: child),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey(settings.readingMode),
                    child: switch (settings.readingMode) {
                      QuranReadingMode.mushafPage => Builder(
                        builder: (_) {
                          final mushafCtrl = _pageControllerFor(
                            QuranReadingMode.mushafPage,
                          );
                          return PageView.builder(
                            controller: mushafCtrl,
                            itemCount: 604,
                            onPageChanged: _onPageChanged,
                            itemBuilder: (context, idx) {
                              final pageNum = idx + 1;
                              final ayahs = contentDb.getAyahsByPage(pageNum);
                              return AnimatedBuilder(
                                animation: mushafCtrl,
                                builder: (context, child) {
                                  double delta = 0;
                                  if (mushafCtrl.positions.length == 1 &&
                                      mushafCtrl.position.haveDimensions) {
                                    delta =
                                        ((mushafCtrl.page ??
                                                    (_currentPage - 1)
                                                        .toDouble()) -
                                                idx)
                                            .abs()
                                            .clamp(0.0, 1.0);
                                  }
                                  final scale = 1.0 - (delta * 0.025);
                                  final opacity = 1.0 - (delta * 0.16);
                                  return Opacity(
                                    opacity: opacity,
                                    child: Transform.scale(
                                      scale: scale,
                                      child: child,
                                    ),
                                  );
                                },
                                child: MushafPageView(
                                  pageNumber: pageNum,
                                  ayahs: ayahs,
                                  surahLookup: _surahMap,
                                  settings: settings,
                                  highlightedAyahId: _highlightedAyahId,
                                  recitingAyahId: recitingAyahId,
                                  chromeVisible: _showChrome,
                                  scrollController: pageNum == _currentPage
                                      ? _scrollControllerFor(
                                          QuranReadingMode.mushafPage,
                                        )
                                      : null,
                                  onSurahInfoTap: (surah) =>
                                      _showSurahIdentitySheet(context, surah),
                                  onAyahTap: (ayah) {
                                    setState(
                                      () => _highlightedAyahId = ayah.id,
                                    );
                                    _showAyahActionSheet(context, ayah);
                                  },
                                ),
                              );
                            },
                          );
                        },
                      ),
                      QuranReadingMode.mushafVerticalScroll =>
                        _buildVerticalMushafMode(
                          context,
                          settings: settings,
                          recitingAyahId: recitingAyahId,
                        ),
                      QuranReadingMode.continuousSurah =>
                        _buildContinuousSurahMode(
                          context,
                          surah: headerSurah,
                          settings: settings,
                          recitingAyahId: recitingAyahId,
                          c: c,
                        ),
                      QuranReadingMode.ayahWithTafsir => PageView.builder(
                        controller: _pageControllerFor(
                          QuranReadingMode.ayahWithTafsir,
                        ),
                        itemCount: 604,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (context, idx) {
                          final pageNum = idx + 1;
                          return _buildAyahWithTafsirPage(
                            context,
                            pageNumber: pageNum,
                            ayahs: contentDb.getAyahsByPage(pageNum),
                            settings: settings,
                            recitingAyahId: recitingAyahId,
                            c: c,
                          );
                        },
                      ),
                      QuranReadingMode.focusSingleAyah =>
                        _buildSingleAyahFocusMode(
                          context,
                          pageAyahs,
                          headerSurah,
                          settings,
                          c,
                        ),
                      QuranReadingMode.hifzBlurTest => PageView.builder(
                        controller: _pageControllerFor(
                          QuranReadingMode.hifzBlurTest,
                        ),
                        itemCount: 604,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (context, idx) {
                          final pageNum = idx + 1;
                          return _buildHifzBlurPage(
                            context,
                            pageNumber: pageNum,
                            ayahs: contentDb.getAyahsByPage(pageNum),
                            settings: settings,
                            recitingAyahId: recitingAyahId,
                            c: c,
                          );
                        },
                      ),
                    },
                  ),
                ),
              ),
            ),

            // Visual Paper Ribbon Bookmark (شريط العلامة الورقي)
            if (isRibbonOnPage)
              Positioned(
                top: 0,
                left: 28,
                child: IgnorePointer(
                  child: Container(
                    width: 24,
                    height: 68,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFB83B35), Color(0xFF8E2622)],
                      ),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(6),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.bookmark_rounded,
                      color: Color(0xFFF6E7C9),
                      size: 16,
                    ),
                  ),
                ),
              ),

            // Floating "Return to Recitation" Pill when user scrolled away
            if (recitedPage != null && recitedPage != _currentPage)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                bottom: _showChrome ? 80 : 18,
                left: 0,
                right: 0,
                child: Center(
                  child: Material(
                    color: c.accent,
                    elevation: 6,
                    shadowColor: c.accent.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _jumpToPage(recitedPage!);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.graphic_eq_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'العودة لموضع التلاوة • ص ${ArabicNormalizer.toArabicDigits(recitedPage)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Top Distraction-Free Chrome Bar
            AnimatedPositioned(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              top: _showChrome ? 8 : -180,
              left: 12,
              right: 12,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: c.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: c.gold.withValues(alpha: 0.30)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _chromeIconButton(
                          tooltip: 'رجوع',
                          icon: Icons.arrow_back_rounded,
                          iconColor: c.textPrimary,
                          bgColor: c.accentSoft.withValues(alpha: 0.6),
                          onPressed: () => Navigator.maybePop(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'سورة ${headerSurah.nameAr}',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                'ص ${ArabicNormalizer.toArabicDigits(_currentPage)} • الجزء ${ArabicNormalizer.toArabicDigits(juzNum)} • ${settings.readingMode.labelAr}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: c.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        // 1-tap Reading Mode quick picker
                        _chromeIconButton(
                          tooltip: 'تبديل طريقة القراءة',
                          icon: _iconForMode(settings.readingMode),
                          iconColor: c.gold,
                          bgColor: c.goldSoft,
                          onPressed: () => _showReadingModePicker(context),
                        ),
                        const SizedBox(width: 6),
                        _chromeIconButton(
                          tooltip: 'إعدادات المصحف والمصحف المعلم',
                          icon: Icons.tune_rounded,
                          iconColor: c.accent,
                          bgColor: c.accentSoft,
                          onPressed: () => _showReaderToolsBottomSheet(
                            context,
                            pageAyahs,
                            headerSurah,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Fast Page Scrubber (60/120fps instant 1..604 page slider)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              bottom: _showChrome ? 8 : -180,
              left: 12,
              right: 12,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: c.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: c.gold.withValues(alpha: 0.30)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _chromeIconButton(
                          tooltip: 'وضع شريط العلامة الورقي هنا',
                          icon: isRibbonOnPage
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          iconColor: isRibbonOnPage
                              ? const Color(0xFFB83B35)
                              : c.gold,
                          bgColor: isRibbonOnPage
                              ? const Color(0xFFB83B35).withValues(alpha: 0.14)
                              : c.goldSoft,
                          onPressed: () {
                            if (pageAyahs.isEmpty) return;
                            final first = pageAyahs.first;
                            userDb.saveRibbonBookmark(
                              ayahId: first.id,
                              surahId: first.surahId,
                              ayahNumber: first.ayahNumber,
                              pageNumber: _currentPage,
                              label:
                                  'سورة ${headerSurah.nameAr} • آية ${ArabicNormalizer.toArabicDigits(first.ayahNumber)}',
                            );
                            ref.read(userDataRevisionProvider.notifier).bump();
                            HapticFeedback.mediumImpact();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                duration: Duration(seconds: 1),
                                content: Text(
                                  'تم نقل شريط العلامة الورقي لهذه الصفحة',
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.goldSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            ArabicNormalizer.toArabicDigits(_currentPage),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: c.gold,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 4,
                              activeTrackColor: c.accent,
                              inactiveTrackColor: c.gold.withValues(
                                alpha: 0.22,
                              ),
                              thumbColor: c.gold,
                              overlayColor: c.gold.withValues(alpha: 0.16),
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 7,
                              ),
                              trackShape: const RoundedRectSliderTrackShape(),
                            ),
                            child: Slider(
                              value: _currentPage.toDouble(),
                              min: 1,
                              max: 604,
                              divisions: 603,
                              label:
                                  'صفحة ${ArabicNormalizer.toArabicDigits(_currentPage)}',
                              onChanged: (val) {
                                final target = val.round();
                                setState(() {
                                  _currentPage = target;
                                  _verticalMushafAnchorPage = target;
                                });
                                final verticalCtrl =
                                    _scrollControllers[QuranReadingMode
                                        .mushafVerticalScroll];
                                if (verticalCtrl != null &&
                                    verticalCtrl.positions.length == 1) {
                                  verticalCtrl.jumpTo(0);
                                }
                                for (final pc in _pageControllers.values) {
                                  if (pc.positions.length == 1) {
                                    pc.jumpToPage(target - 1);
                                  }
                                }
                              },
                            ),
                          ),
                        ),
                        Tooltip(
                          message: audioState.isPlaying
                              ? 'إيقاف التلاوة مؤقتاً'
                              : 'تلاوة السورة بصوت الشيخ',
                          child: Material(
                            color: c.accent,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                if (audioState.hasActiveSession &&
                                    audioState.mode !=
                                        TarteelAudioMode.liveRadio) {
                                  ref
                                      .read(audioControllerProvider.notifier)
                                      .togglePlayPause();
                                  return;
                                }
                                if (pageAyahs.isEmpty) return;
                                ref
                                    .read(audioControllerProvider.notifier)
                                    .playFullSurah(
                                      surahId: headerSurah.id,
                                      surahName: headerSurah.nameAr,
                                    );
                              },
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: Icon(
                                  audioState.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _jumpToPage(int target) {
    final safe = target.clamp(1, 604);
    setState(() {
      _currentPage = safe;
      _verticalMushafAnchorPage = safe;
      _focusAyahIndex = 0;
      _revealedAyahIds.clear();
    });
    final verticalCtrl =
        _scrollControllers[QuranReadingMode.mushafVerticalScroll];
    if (verticalCtrl != null && verticalCtrl.positions.length == 1) {
      verticalCtrl.jumpTo(0);
    }
    for (final pc in _pageControllers.values) {
      if (pc.positions.length == 1) {
        pc.animateToPage(
          safe - 1,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    }
    _recordCurrentPageVisit(safe);
  }

  void _onPageChanged(int idx) {
    final newPage = idx + 1;
    setState(() {
      _currentPage = newPage;
      _focusAyahIndex = 0;
      _revealedAyahIds.clear();
    });
    _recordCurrentPageVisit(newPage);
  }

  IconData _iconForMode(QuranReadingMode mode) {
    return switch (mode) {
      QuranReadingMode.mushafPage => Icons.menu_book_rounded,
      QuranReadingMode.mushafVerticalScroll => Icons.view_agenda_outlined,
      QuranReadingMode.continuousSurah => Icons.view_day_outlined,
      QuranReadingMode.ayahWithTafsir => Icons.chrome_reader_mode_outlined,
      QuranReadingMode.focusSingleAyah => Icons.crop_portrait_rounded,
      QuranReadingMode.hifzBlurTest => Icons.school_outlined,
    };
  }

  Widget _chromeIconButton({
    required String tooltip,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, color: iconColor, size: 20),
          ),
        ),
      ),
    );
  }

  // ==================== MODE 1B: VERTICAL SCROLLING MUSHAF PAGES ====================

  Widget _buildVerticalMushafMode(
    BuildContext context, {
    required AppSettingsState settings,
    required int? recitingAyahId,
  }) {
    final contentDb = ref.read(contentDatabaseProvider);
    final anchor = _verticalMushafAnchorPage.clamp(1, 604);
    final centerKey = ValueKey<String>('vertical_mushaf_anchor_$anchor');
    final scrollCtrl = _scrollControllerFor(
      QuranReadingMode.mushafVerticalScroll,
    );

    Widget buildEmbeddedPage(int pageNum) {
      final ayahs = contentDb.getAyahsByPage(pageNum);
      return MushafPageView(
        key: ValueKey<int>(pageNum),
        pageNumber: pageNum,
        ayahs: ayahs,
        surahLookup: _surahMap,
        settings: settings,
        highlightedAyahId: _highlightedAyahId,
        recitingAyahId: recitingAyahId,
        isEmbeddedInVerticalList: true,
        onSurahInfoTap: (surah) => _showSurahIdentitySheet(context, surah),
        onAyahTap: (ayah) {
          setState(() {
            _highlightedAyahId = ayah.id;
            if (_currentPage != pageNum) {
              _currentPage = pageNum;
            }
          });
          _recordCurrentPageVisit(pageNum);
          _showAyahActionSheet(context, ayah);
        },
      );
    }

    return CustomScrollView(
      key: ValueKey<int>(anchor),
      controller: scrollCtrl,
      center: centerKey,
      slivers: [
        // Top breathing room above page 1 (or anchor)
        SliverPadding(
          padding: EdgeInsets.only(top: _showChrome ? 72 : 14),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, idx) {
              final pageNum = anchor - 1 - idx;
              if (pageNum < 1) return null;
              return buildEmbeddedPage(pageNum);
            }, childCount: anchor - 1),
          ),
        ),
        // Anchor page & all following pages down to 604
        SliverPadding(
          key: centerKey,
          padding: EdgeInsets.only(bottom: _showChrome ? 92 : 20),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, idx) {
              final pageNum = anchor + idx;
              if (pageNum > 604) return null;
              return buildEmbeddedPage(pageNum);
            }, childCount: 604 - anchor + 1),
          ),
        ),
      ],
    );
  }

  // ==================== MODE 2: CONTINUOUS SURAH SCROLL ====================

  Widget _buildContinuousSurahMode(
    BuildContext context, {
    required SurahEntity surah,
    required AppSettingsState settings,
    required int? recitingAyahId,
    required TarteelPalette c,
  }) {
    final contentDb = ref.read(contentDatabaseProvider);
    final ayahs = contentDb.getAyahsBySurah(surah.id);
    final wordMeanings = contentDb.getWordMeaningsForSurah(surah.id);

    return ListView.builder(
      controller: _scrollControllerFor(QuranReadingMode.continuousSurah),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s16,
        _showChrome ? 86 : AppSpacing.s24,
        AppSpacing.s16,
        _showChrome ? 96 : AppSpacing.s32,
      ),
      itemCount: ayahs.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s16),
            child: MushafSurahCartouche(
              surah: surah,
              showThemeInline: settings.showSurahThemeBanner,
              onInfoTap: () => _showSurahIdentitySheet(context, surah),
            ),
          );
        }
        final ayah = ayahs[index - 1];
        final meanings = wordMeanings[ayah.id] ?? const [];
        final isLast = index == ayahs.length;
        return Column(
          children: [
            _buildInteractiveAyahTile(
              context,
              ayah: ayah,
              meanings: meanings,
              settings: settings,
              isReciting: recitingAyahId == ayah.id,
              c: c,
            ),
            if (!isLast)
              Divider(
                color: c.borderSubtle.withValues(alpha: 0.7),
                height: 1,
                indent: 14,
                endIndent: 14,
              ),
          ],
        );
      },
    );
  }

  Widget _buildInteractiveAyahTile(
    BuildContext context, {
    required AyahEntity ayah,
    required List<WordMeaningEntity> meanings,
    required AppSettingsState settings,
    required bool isReciting,
    required TarteelPalette c,
  }) {
    final useHafs = settings.quranFontFamily == QuranFontFamily.kfgqpcHafs;
    final baseStyle = AppTypography.quranTextStyle(
      c,
      fontSize: settings.quranFontSize,
      isSeniorMode: settings.isSeniorMode,
      fontFamily: settings.quranFontFamily.fontFamily,
    );

    // Strip any trailing marker from mushafText so we never draw two rosettes
    final rawText = useHafs
        ? ayah.mushafText.replaceFirst(RegExp(r'[\u00A0\s]*[٠-٩]+$'), '').trim()
        : ayah.textUthmani;

    final words = rawText.split(' ');
    final spans = <InlineSpan>[];

    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final normWord = ArabicNormalizer.normalize(w);
      WordMeaningEntity? matched;
      for (final wm in meanings) {
        if (normWord.length >= 3 &&
            (normWord.contains(wm.wordClean) ||
                wm.wordClean.contains(normWord))) {
          matched = wm;
          break;
        }
      }

      if (matched != null) {
        final captured = matched;
        spans.add(
          TextSpan(
            text: i == words.length - 1 ? w : '$w ',
            style: baseStyle.copyWith(
              decoration: TextDecoration.underline,
              decorationStyle: TextDecorationStyle.dotted,
              decorationColor: c.gold,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () => _showWordMeaningTooltip(context, captured),
          ),
        );
      } else {
        spans.add(TextSpan(text: i == words.length - 1 ? w : '$w '));
      }
    }

    // KFGQPCHafs renders a single ornate rosette from NBSP + Arabic-Indic digits;
    // other fonts use the Unicode End-of-Ayah glyph \u06DD + digits.
    final ayahEndMarker = useHafs
        ? '\u00A0${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)}'
        : ' \u06DD${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)}';

    return InkWell(
      onTap: () => _showAyahActionSheet(context, ayah),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isReciting ? c.goldSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: RichText(
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
          textScaler: MediaQuery.textScalerOf(context),
          text: TextSpan(
            style: baseStyle,
            children: [
              ...spans,
              TextSpan(
                text: '$ayahEndMarker ',
                style: baseStyle.copyWith(
                  color: c.gold,
                  fontSize: useHafs
                      ? baseStyle.fontSize
                      : baseStyle.fontSize! * 0.9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== MODE 3: AYAH + TAFSIR STUDY MODE ====================

  Widget _buildAyahWithTafsirPage(
    BuildContext context, {
    required int pageNumber,
    required List<AyahEntity> ayahs,
    required AppSettingsState settings,
    required int? recitingAyahId,
    required TarteelPalette c,
  }) {
    final baseStyle = AppTypography.quranTextStyle(
      c,
      fontSize: settings.quranFontSize,
      isSeniorMode: settings.isSeniorMode,
      fontFamily: settings.quranFontFamily.fontFamily,
    );

    return ListView(
      controller: pageNumber == _currentPage
          ? _scrollControllerFor(QuranReadingMode.ayahWithTafsir)
          : null,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s16,
        _showChrome ? 76 : AppSpacing.s16,
        AppSpacing.s16,
        _showChrome ? 92 : AppSpacing.s24,
      ),
      children: [
        for (final ayah in ayahs) ...[
          if (ayah.ayahNumber == 1 && _surahMap[ayah.surahId] != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MushafSurahCartouche(
                surah: _surahMap[ayah.surahId]!,
                showThemeInline: true,
                onInfoTap: () =>
                    _showSurahIdentitySheet(context, _surahMap[ayah.surahId]!),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s16),
              borderColor: recitingAyahId == ayah.id
                  ? c.gold.withValues(alpha: 0.6)
                  : null,
              onTap: () => _showAyahActionSheet(context, ayah),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.goldSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'آية ${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: c.gold,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'استماع للآية',
                        onPressed: () {
                          ref
                              .read(audioControllerProvider.notifier)
                              .playAyah(
                                surahId: ayah.surahId,
                                surahName:
                                    _surahMap[ayah.surahId]?.nameAr ?? '',
                                ayahNumber: ayah.ayahNumber,
                                endAyahNumber: ayah.ayahNumber,
                              );
                        },
                        icon: Icon(
                          Icons.volume_up_outlined,
                          size: 19,
                          color: c.accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    settings.quranFontFamily == QuranFontFamily.kfgqpcHafs
                        ? ayah.mushafText
                        : ayah.textUthmani,
                    textAlign: TextAlign.right,
                    style: baseStyle,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ayah.tafsirMuyassar,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: c.textBody),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ==================== MODE 4: SINGLE-AYAH FOCUS MODE ====================

  Widget _buildSingleAyahFocusMode(
    BuildContext context,
    List<AyahEntity> ayahs,
    SurahEntity surah,
    AppSettingsState settings,
    TarteelPalette c,
  ) {
    if (ayahs.isEmpty) return const SizedBox.shrink();
    final safeIdx = _focusAyahIndex.clamp(0, ayahs.length - 1);
    final ayah = ayahs[safeIdx];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s24,
        _showChrome ? 84 : AppSpacing.s24,
        AppSpacing.s24,
        _showChrome ? 96 : AppSpacing.s24,
      ),
      child: Column(
        children: [
          Expanded(
            child: CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: c.goldSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'آية ${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)} • صفحة ${ArabicNormalizer.toArabicDigits(_currentPage)}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: c.gold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    Text(
                      settings.quranFontFamily == QuranFontFamily.kfgqpcHafs
                          ? ayah.mushafText
                          : '﴿${ayah.textUthmani}﴾',
                      textAlign: TextAlign.center,
                      style: AppTypography.quranTextStyle(
                        c,
                        fontSize: settings.quranFontSize + 4,
                        isSeniorMode: settings.isSeniorMode,
                        fontFamily: settings.quranFontFamily.fontFamily,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s24),
                    Divider(color: c.borderSubtle),
                    const SizedBox(height: AppSpacing.s16),
                    Text(
                      ayah.tafsirMuyassar,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: safeIdx > 0
                    ? () => setState(() => _focusAyahIndex = safeIdx - 1)
                    : null,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                label: const Text('السابقة'),
              ),
              IconButton.filledTonal(
                onPressed: () {
                  ref
                      .read(audioControllerProvider.notifier)
                      .playAyah(
                        surahId: ayah.surahId,
                        surahName: surah.nameAr,
                        ayahNumber: ayah.ayahNumber,
                        endAyahNumber: ayah.ayahNumber,
                      );
                },
                icon: const Icon(Icons.volume_up_rounded),
              ),
              FilledButton.icon(
                onPressed: safeIdx < ayahs.length - 1
                    ? () => setState(() => _focusAyahIndex = safeIdx + 1)
                    : null,
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                label: const Text('التالية'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== MODE 5: HIFZ SILENT BLUR-TEST MODE ====================

  Widget _buildHifzBlurPage(
    BuildContext context, {
    required int pageNumber,
    required List<AyahEntity> ayahs,
    required AppSettingsState settings,
    required int? recitingAyahId,
    required TarteelPalette c,
  }) {
    final baseStyle = AppTypography.quranTextStyle(
      c,
      fontSize: settings.quranFontSize,
      isSeniorMode: settings.isSeniorMode,
      fontFamily: settings.quranFontFamily.fontFamily,
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.s24,
        _showChrome ? 76 : AppSpacing.s24,
        AppSpacing.s24,
        _showChrome ? 92 : AppSpacing.s24,
      ),
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.goldSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.school_outlined, color: c.gold, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'اختبار الحفظ الصامت: المس أي آية مخفية لكشفها والتأكد من حفظك',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: c.textPrimary),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _revealedAyahIds.clear()),
                child: const Text('إخفاء الكل'),
              ),
            ],
          ),
        ),
        for (final ayah in ayahs) ...[
          Builder(
            builder: (_) {
              final revealed = _revealedAyahIds.contains(ayah.id);
              final textWidget = Text(
                settings.quranFontFamily == QuranFontFamily.kfgqpcHafs
                    ? ayah.mushafText
                    : '${ayah.textUthmani} ﴿${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)}﴾',
                textAlign: TextAlign.justify,
                textDirection: TextDirection.rtl,
                style: baseStyle,
              );

              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (revealed) {
                      _revealedAyahIds.remove(ayah.id);
                    } else {
                      _revealedAyahIds.add(ayah.id);
                    }
                  });
                },
                onLongPress: () => _showAyahActionSheet(context, ayah),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: recitingAyahId == ayah.id ? c.goldSoft : c.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: revealed
                      ? textWidget
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                            child: Opacity(opacity: 0.4, child: textWidget),
                          ),
                        ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  // ==================== SHEETS & DIALOGS ====================

  void _showReadingModePicker(BuildContext context) {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return Consumer(
          builder: (ctx, ref, _) {
            final current = ref.watch(appSettingsProvider).readingMode;
            return SafeArea(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s24,
                  AppSpacing.s8,
                  AppSpacing.s24,
                  AppSpacing.s24,
                ),
                children: [
                  Text(
                    'اختر طريقة القراءة المناسبة لك',
                    style: Theme.of(ctx).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  for (final mode in QuranReadingMode.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: CalmCard(
                        padding: const EdgeInsets.all(14),
                        borderColor: current == mode
                            ? c.gold.withValues(alpha: 0.7)
                            : null,
                        onTap: () {
                          ref
                              .read(appSettingsProvider.notifier)
                              .setReadingMode(mode);
                          Navigator.pop(ctx);
                        },
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: current == mode
                                    ? c.goldSoft
                                    : c.accentSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                _iconForMode(mode),
                                color: current == mode ? c.gold : c.accent,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mode.labelAr,
                                    style: Theme.of(ctx).textTheme.titleMedium,
                                  ),
                                  Text(
                                    mode.descriptionAr,
                                    style: Theme.of(ctx).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            if (current == mode)
                              Icon(Icons.check_circle_rounded, color: c.gold),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSurahIdentitySheet(BuildContext context, SurahEntity surah) {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'بطاقة هوية سورة ${surah.nameAr}',
                  style: Theme.of(ctx).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  '${surah.revelationType} • ${ArabicNormalizer.toArabicDigits(surah.ayahCount)} آية • تبدأ من الصفحة ${ArabicNormalizer.toArabicDigits(surah.startPage)}',
                  style: Theme.of(ctx).textTheme.labelLarge
                      ?.copyWith(color: c.gold),
                ),
                const SizedBox(height: AppSpacing.s16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  decoration: BoxDecoration(
                    color: c.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    surah.coreThemeSummary,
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

  void _showWordMeaningTooltip(BuildContext context, WordMeaningEntity wm) {
    final c = context.colors;
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: c.goldSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        wm.wordAr,
                        style: AppTypography.quranTextStyle(
                          c,
                          fontSize: 24,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'معنى الكلمة القرآنية',
                      style: Theme.of(ctx).textTheme.labelLarge
                          ?.copyWith(color: c.gold),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                Text(wm.meaningAr, style: Theme.of(ctx).textTheme.bodyLarge),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAyahActionSheet(BuildContext context, AyahEntity ayah) {
    final c = context.colors;
    final userDb = ref.read(userDatabaseProvider);
    final surah =
        _surahMap[ayah.surahId] ??
        ref.read(contentDatabaseProvider).getSurahById(ayah.surahId);
    final existingReflection = userDb.getReflectionForAyah(ayah.id);
    final isBookmarked = userDb.isAyahBookmarked(ayah.id);
    final refLabel =
        'سورة ${surah.nameAr} • الآية ${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)}';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s24,
              AppSpacing.s8,
              AppSpacing.s24,
              AppSpacing.s24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(refLabel, style: Theme.of(ctx).textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  ayah.mushafText,
                  style: AppTypography.quranTextStyle(c, fontSize: 23),
                ),
                const SizedBox(height: AppSpacing.s16),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  decoration: BoxDecoration(
                    color: c.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'التفسير الميسر (Offline)',
                        style: Theme.of(ctx).textTheme.labelLarge
                            ?.copyWith(color: c.gold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ayah.tafsirMuyassar,
                        style: Theme.of(ctx).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ActionChip(
                      avatar: Icon(Icons.play_arrow_rounded, color: c.accent),
                      label: const Text('استماع للآية'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        ref
                            .read(audioControllerProvider.notifier)
                            .playAyah(
                              surahId: ayah.surahId,
                              surahName: surah.nameAr,
                              ayahNumber: ayah.ayahNumber,
                            );
                      },
                    ),
                    ActionChip(
                      avatar: Icon(
                        Icons.record_voice_over_rounded,
                        color: c.gold,
                      ),
                      label: const Text('المصحف المعلم (ردّد ٣ مرات)'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        ref
                            .read(audioControllerProvider.notifier)
                            .playAyah(
                              surahId: ayah.surahId,
                              surahName: surah.nameAr,
                              ayahNumber: ayah.ayahNumber,
                              muallimMode: true,
                              repeatPerAyah: 3,
                            );
                      },
                    ),
                    ActionChip(
                      avatar: Icon(
                        isBookmarked
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: c.gold,
                      ),
                      label: Text(
                        isBookmarked ? 'إزالة من المحفوظات' : 'حفظ الآية',
                      ),
                      onPressed: () {
                        userDb.toggleAyahBookmark(
                          ayahId: ayah.id,
                          surahId: ayah.surahId,
                          ayahNumber: ayah.ayahNumber,
                          pageNumber: ayah.pageNumber,
                          label: refLabel,
                        );
                        ref.read(userDataRevisionProvider.notifier).bump();
                        Navigator.pop(ctx);
                      },
                    ),
                    ActionChip(
                      avatar: Icon(Icons.edit_note_rounded, color: c.accent),
                      label: Text(
                        existingReflection == null
                            ? 'كتابة خاطرة تدبر'
                            : 'تعديل خاطرتي',
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showReflectionDialog(
                          context,
                          ayah,
                          surah.nameAr,
                          existingReflection?.noteText ?? '',
                        );
                      },
                    ),
                    ActionChip(
                      avatar: Icon(Icons.ios_share_rounded, color: c.accent),
                      label: const Text('بطاقة مشاركة'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        ShareCardSheet.show(
                          context,
                          headerLabel: 'القرآن الكريم',
                          mainArabicText: '﴿${ayah.textUthmani}﴾',
                          sourceLabel: refLabel,
                          reflectionOrTranslation: ayah.tafsirMuyassar,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showReflectionDialog(
    BuildContext context,
    AyahEntity ayah,
    String surahName,
    String initialNote,
  ) {
    final ctrl = TextEditingController(text: initialNote);
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(
            'خاطرة تدبر • سورة $surahName (${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)})',
          ),
          content: TextField(
            controller: ctrl,
            maxLines: 4,
            autofocus: true,
            decoration: const InputDecoration(
              hintText:
                  'اكتب ما لامس قلبك في هذه الآية ليُحفظ في دفتر تدبرك...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                ref
                    .read(userDatabaseProvider)
                    .upsertReflection(
                      ayahId: ayah.id,
                      surahId: ayah.surahId,
                      ayahNumber: ayah.ayahNumber,
                      surahNameAr: surahName,
                      ayahSnippet: ayah.textUthmani,
                      noteText: ctrl.text,
                    );
                ref.read(userDataRevisionProvider.notifier).bump();
                Navigator.pop(ctx);
              },
              child: const Text('حفظ في دفتري'),
            ),
          ],
        );
      },
    );
  }

  void _showReaderToolsBottomSheet(
    BuildContext context,
    List<AyahEntity> pageAyahs,
    SurahEntity headerSurah,
  ) {
    ReaderSettingsSheet.show(
      context,
      pageAyahs: pageAyahs,
      headerSurah: headerSurah,
      autoScrollSpeed: _autoScrollSpeed,
      onAutoScrollSpeedChanged: _setAutoScrollSpeed,
    );
  }
}
