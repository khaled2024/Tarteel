import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/database/models/content_models.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../data/surah_mind_maps.dart';

/// Interactive Visual Surah Mind-Map Screen for Kids & Memorization:
/// 1) Play Full Mind-Map Journey (step 1 -> 2 -> 3...)
/// 2) "Test Your Hifz" Quiz Mode (hides Ayah phrases, keeps story hints)
/// 3) Two Views: Vertical Story Tree & 2D Interactive Pan/Zoom Flowchart
/// 4) Direct "Word-by-Word" link on every node -> opens KidsQuranScreen at that Ayah
/// 5) Kids Star Progress & Completion Badge
class KidsMindMapScreen extends ConsumerStatefulWidget {
  const KidsMindMapScreen({super.key});

  @override
  ConsumerState<KidsMindMapScreen> createState() => _KidsMindMapScreenState();
}

class _KidsMindMapScreenState extends ConsumerState<KidsMindMapScreen> {
  int _surahId = 98; // Al-Bayyinah flagship Mind Map
  int? _playingStep;
  bool _isPlayingAllMap = false;
  bool _isLoadingAudio = false;
  int _playbackSessionId = 0;

  bool _quizMode = false;
  bool _treeCanvasMode = false;
  final Set<int> _revealedSteps = {};
  final Set<int> _completedSteps = {};

  AudioPlayer? _player;
  final TransformationController _blueprintController =
      TransformationController();
  bool _didInitBlueprintScale = false;

  @override
  void dispose() {
    _playbackSessionId++;
    _player?.dispose();
    _blueprintController.dispose();
    super.dispose();
  }

  void _resetBlueprintView() {
    _blueprintController.value = Matrix4.identity()..scale(0.58);
  }

  void _zoomBlueprint(double factor) {
    final currentScale = _blueprintController.value.getMaxScaleOnAxis();
    final targetScale = (currentScale * factor).clamp(0.35, 2.6);
    final ratio = targetScale / currentScale;
    final next = _blueprintController.value.clone()..scale(ratio);
    _blueprintController.value = next;
  }

  Future<AudioPlayer> _ensurePlayer() async {
    _player ??= AudioPlayer();
    return _player!;
  }

  Future<void> _stopPlayback() async {
    _playbackSessionId++;
    try {
      await _player?.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _playingStep = null;
        _isPlayingAllMap = false;
        _isLoadingAudio = false;
      });
    }
  }

  Future<void> _reciteNodeRange(
    MindMapNode node,
    int surahId,
    String reciterId,
    int session,
  ) async {
    final p = await _ensurePlayer();
    for (var ayahNum = node.startAyah; ayahNum <= node.endAyah; ayahNum++) {
      if (session != _playbackSessionId || !mounted) return;
      final url = TarteelAudioController.buildEveryAyahUrl(
        reciterId,
        surahId,
        ayahNum,
      );
      await p.stop();
      if (session != _playbackSessionId || !mounted) return;
      await setTaggedAudioSource(
        p,
        url,
        id: 'mindmap_${surahId}_$ayahNum',
        title: node.title,
        artist: 'الخريطة الذهنية',
      );
      if (session != _playbackSessionId || !mounted) return;
      if (mounted) setState(() => _isLoadingAudio = false);
      await p.play();
    }
  }

  Future<void> _togglePlayNode(
    MindMapNode node,
    int surahId,
    String reciterId,
  ) async {
    HapticFeedback.selectionClick();
    if (_quizMode && !_revealedSteps.contains(node.stepNumber)) {
      setState(() {
        _revealedSteps.add(node.stepNumber);
        _completedSteps.add(node.stepNumber);
      });
    }

    if (_playingStep == node.stepNumber && !_isPlayingAllMap) {
      await _stopPlayback();
      return;
    }

    final session = ++_playbackSessionId;
    setState(() {
      _isPlayingAllMap = false;
      _playingStep = node.stepNumber;
      _isLoadingAudio = true;
      _completedSteps.add(node.stepNumber);
    });

    try {
      await _reciteNodeRange(node, surahId, reciterId, session);
      if (session == _playbackSessionId && mounted) {
        setState(() {
          _playingStep = null;
          _isLoadingAudio = false;
        });
      }
    } catch (_) {
      _handlePlaybackError(session);
    }
  }

  Future<void> _togglePlayAllMap(
    SurahMindMapData mapData,
    String reciterId,
  ) async {
    HapticFeedback.selectionClick();
    if (_isPlayingAllMap) {
      await _stopPlayback();
      return;
    }

    final session = ++_playbackSessionId;
    setState(() {
      _isPlayingAllMap = true;
    });

    try {
      for (final node in mapData.nodes) {
        if (session != _playbackSessionId || !mounted) return;
        setState(() {
          _playingStep = node.stepNumber;
          _isLoadingAudio = true;
          _completedSteps.add(node.stepNumber);
          if (_quizMode) _revealedSteps.add(node.stepNumber);
        });
        await _reciteNodeRange(node, _surahId, reciterId, session);
        if (session != _playbackSessionId || !mounted) return;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (session == _playbackSessionId && mounted) {
        setState(() {
          _isPlayingAllMap = false;
          _playingStep = null;
          _isLoadingAudio = false;
        });
      }
    } catch (_) {
      _handlePlaybackError(session);
    }
  }

  void _handlePlaybackError(int session) {
    if (session == _playbackSessionId && mounted) {
      setState(() {
        _isPlayingAllMap = false;
        _playingStep = null;
        _isLoadingAudio = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('تأكد من الاتصال بالإنترنت لسماع تلاوة المقطع'),
        ),
      );
    }
  }

  Future<void> _showSurahPicker(List<SurahEntity> surahs) async {
    final c = context.colors;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          maxChildSize: 0.92,
          minChildSize: 0.45,
          expand: false,
          builder: (_, scrollCtrl) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Text(
                    'اختر السورة لعرض خريطتها الذهنية',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: surahs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (_, idx) {
                      final s = surahs[idx];
                      final selected = s.id == _surahId;
                      final hasDetailed = SurahMindMapRepository
                          .handcraftedSurahIds
                          .contains(s.id);
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tileColor: selected ? c.accentSoft : c.surfaceElevated,
                        leading: CircleAvatar(
                          backgroundColor: selected ? c.accent : c.goldSoft,
                          foregroundColor: selected ? Colors.white : c.gold,
                          radius: 18,
                          child: Text(
                            ArabicNormalizer.toArabicDigits(s.id),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Text('سورة ${s.nameAr}'),
                            if (hasDetailed) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: c.goldSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'خريطة وشرح للأطفال',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: c.gold,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${ArabicNormalizer.toArabicDigits(s.ayahCount)} آية • ${s.revelationType}',
                        ),
                        trailing: selected
                            ? Icon(Icons.check_circle_rounded, color: c.accent)
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          _stopPlayback();
                          setState(() {
                            _surahId = s.id;
                            _revealedSteps.clear();
                            _completedSteps.clear();
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final contentDb = ref.read(contentDatabaseProvider);
    final surahs = contentDb.getAllSurahs();
    final surah = contentDb.getSurahById(_surahId);
    final ayahs = contentDb.getAyahsBySurah(_surahId);
    final mapData = SurahMindMapRepository.getForSurah(surah, ayahs);

    final allCompleted = mapData.nodes.isNotEmpty &&
        _completedSteps.length >= mapData.nodes.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الخريطة الذهنية للقرآن'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Modern Hero Control Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s8,
                AppSpacing.s16,
                AppSpacing.s8,
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      c.accentSoft,
                      c.goldSoft.withValues(alpha: 0.45),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: c.gold.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _showSurahPicker(surahs),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: c.surface,
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(
                                      color: c.gold.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.account_tree_rounded,
                                    color: c.gold,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              'سورة ${mapData.surahName}',
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            size: 18,
                                            color: c.textSecondary,
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${ArabicNormalizer.toArabicDigits(_completedSteps.length)} من ${ArabicNormalizer.toArabicDigits(mapData.nodes.length)} خطوات',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Segmented List vs 2D Tree Switcher
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: c.surface.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _viewToggleBtn(
                                c,
                                tooltip: 'عرض القائمة',
                                icon: Icons.view_agenda_outlined,
                                selected: !_treeCanvasMode,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _treeCanvasMode = false);
                                },
                              ),
                              _viewToggleBtn(
                                c,
                                tooltip: 'لوحة شجرية',
                                icon: Icons.hub_outlined,
                                selected: _treeCanvasMode,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _treeCanvasMode = true);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: mapData.nodes.isEmpty
                            ? 0
                            : (_completedSteps.length / mapData.nodes.length)
                                .clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: c.surface.withValues(alpha: 0.7),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          allCompleted ? c.gold : c.accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  _isPlayingAllMap ? c.gold : c.accent,
                              foregroundColor: c.onAccent,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => _togglePlayAllMap(
                              mapData,
                              settings.selectedReciterId,
                            ),
                            icon: Icon(
                              _isPlayingAllMap
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _isPlayingAllMap
                                  ? 'إيقاف الرحلة'
                                  : 'تشغيل الخريطة',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor:
                                  _quizMode ? c.goldSoft : c.surface,
                              side: BorderSide(
                                color: _quizMode
                                    ? c.gold
                                    : c.gold.withValues(alpha: 0.4),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _quizMode = !_quizMode;
                                _revealedSteps.clear();
                              });
                            },
                            icon: Icon(
                              _quizMode
                                  ? Icons.visibility_off_rounded
                                  : Icons.psychology_alt_outlined,
                              size: 18,
                              color: c.gold,
                            ),
                            label: Text(
                              _quizMode ? 'إظهار الكل' : 'اختبر حفظك',
                              style: TextStyle(
                                fontSize: 13,
                                color: c.gold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Star Celebration Banner when Surah Map Completed ──
            if (allCompleted)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  0,
                  AppSpacing.s16,
                  8,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: c.goldSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.gold.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.emoji_events_rounded, color: c.gold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'أحسنت يا بطل! أتممت خريطة سورة ${surah.nameAr}',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                color: c.gold,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.star_rounded, color: c.gold),
                    ],
                  ),
                ),
              ),

            // ── Body: Either 2D Interactive Flowchart or Vertical Story Tree ──
            Expanded(
              child: _treeCanvasMode
                  ? _buildInteractive2DTree(
                      context,
                      c,
                      surah,
                      mapData,
                      settings,
                    )
                  : _buildVerticalStoryTree(
                      context,
                      c,
                      surah,
                      mapData,
                      settings,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteractive2DTree(
    BuildContext context,
    TarteelPalette c,
    SurahEntity surah,
    SurahMindMapData mapData,
    AppSettingsState settings,
  ) {
    if (!_didInitBlueprintScale) {
      _didInitBlueprintScale = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _resetBlueprintView();
      });
    }

    return Stack(
      children: [
        // Subtle Blueprint Grid Background
        Positioned.fill(
          child: CustomPaint(
            painter: _BlueprintGridPainter(
              lineColor: c.borderSubtle.withValues(alpha: 0.45),
            ),
          ),
        ),
        InteractiveViewer(
          transformationController: _blueprintController,
          minScale: 0.35,
          maxScale: 2.6,
          boundaryMargin: const EdgeInsets.all(240),
          constrained: false,
          child: SizedBox(
            width: 1080,
            child: Padding(
              padding: const EdgeInsets.all(36),
              child: Column(
                children: [
                  _buildRootNode(context, c, surah, mapData, settings),
                  SizedBox(
                    height: 44,
                    width: 560,
                    child: CustomPaint(
                      painter: _SubForkPainter(color: c.gold, branches: 2),
                    ),
                  ),
                  ...List.generate((mapData.nodes.length / 2).ceil(), (rowIdx) {
                    final rightIdx = rowIdx * 2;
                    final leftIdx = rightIdx + 1;
                    final rightNode = mapData.nodes[rightIdx];
                    final leftNode = leftIdx < mapData.nodes.length
                        ? mapData.nodes[leftIdx]
                        : null;
                    final isLastRow =
                        rowIdx == (mapData.nodes.length / 2).ceil() - 1;

                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildNodeCard(
                                context,
                                c,
                                rightNode,
                                settings,
                                compact: true,
                              ),
                            ),
                            const SizedBox(width: 48),
                            Expanded(
                              child: leftNode != null
                                  ? _buildNodeCard(
                                      context,
                                      c,
                                      leftNode,
                                      settings,
                                      compact: true,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                        if (!isLastRow)
                          SizedBox(
                            height: 36,
                            width: 560,
                            child: CustomPaint(
                              painter: _SubForkPainter(
                                color: c.gold.withValues(alpha: 0.65),
                                branches: 2,
                              ),
                            ),
                          ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
        // Floating Zoom Controls (+ / - / Fit)
        Positioned(
          bottom: 16,
          left: 16,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.gold.withValues(alpha: 0.35)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'تكبير',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _zoomBlueprint(1.25),
                  icon: Icon(Icons.add_rounded, color: c.accent),
                ),
                IconButton(
                  tooltip: 'تصغير',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _zoomBlueprint(0.8),
                  icon: Icon(Icons.remove_rounded, color: c.accent),
                ),
                IconButton(
                  tooltip: 'عرض الخريطة كاملة',
                  visualDensity: VisualDensity.compact,
                  onPressed: _resetBlueprintView,
                  icon: Icon(Icons.fit_screen_rounded, color: c.gold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalStoryTree(
    BuildContext context,
    TarteelPalette c,
    SurahEntity surah,
    SurahMindMapData mapData,
    AppSettingsState settings,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s16,
        4,
        AppSpacing.s16,
        AppSpacing.s32,
      ),
      children: [
        _buildRootNode(context, c, surah, mapData, settings),
        Center(
          child: SizedBox(
            height: 26,
            width: 24,
            child: CustomPaint(
              painter: _StemArrowPainter(color: c.gold),
            ),
          ),
        ),
        ...List.generate(mapData.nodes.length, (i) {
          final node = mapData.nodes[i];
          final isLast = i == mapData.nodes.length - 1;
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 38,
                  child: CustomPaint(
                    painter: _BranchSpinePainter(
                      color: node.color,
                      isLast: isLast,
                    ),
                    child: Align(
                      alignment: const Alignment(0, -0.65),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: node.color,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: node.color.withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            ArabicNormalizer.toArabicDigits(node.stepNumber),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                    child: _buildNodeCard(context, c, node, settings),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildRootNode(
    BuildContext context,
    TarteelPalette c,
    SurahEntity surah,
    SurahMindMapData mapData,
    AppSettingsState settings,
  ) {
    return Center(
      child: Column(
        children: [
          Text(
            'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
            style: AppTypography.quranTextStyle(
              c,
              fontSize: 16,
              fontFamily: settings.quranFontFamily.fontFamily,
            ).copyWith(color: c.gold),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [c.accent, c.accent.withValues(alpha: 0.85)],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: c.accent.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  'سورة ${surah.nameAr}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: c.onAccent,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  mapData.mainTheme,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: c.onAccent.withValues(alpha: 0.88),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _adaptiveNodeColor(Color raw, TarteelPalette c) {
    if (!c.isDark) return raw;
    final hsl = HSLColor.fromColor(raw);
    return hsl
        .withLightness((hsl.lightness + 0.28).clamp(0.62, 0.76))
        .withSaturation((hsl.saturation * 0.85).clamp(0.35, 0.68))
        .toColor();
  }

  Widget _buildNodeCard(
    BuildContext context,
    TarteelPalette c,
    MindMapNode node,
    AppSettingsState settings, {
    bool compact = false,
  }) {
    final isPlaying = _playingStep == node.stepNumber;
    final isHidden = _quizMode && !_revealedSteps.contains(node.stepNumber);
    final accent = _adaptiveNodeColor(node.color, c);

    return CalmCard(
      padding: EdgeInsets.all(compact ? 12 : 14),
      borderColor:
          isPlaying ? accent : accent.withValues(alpha: c.isDark ? 0.32 : 0.38),
      onTap: () => _togglePlayNode(node, _surahId, settings.selectedReciterId),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(node.icon, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      node.title,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      node.ayahLabel,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              // Word-by-Word link for this node's first Ayah
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'تدرّب كلمة بكلمة',
                onPressed: () {
                  _stopPlayback();
                  context.push(
                    '/kids-quran?surah=$_surahId&ayah=${node.startAyah}',
                  );
                },
                icon: Icon(
                  Icons.child_care_rounded,
                  size: 19,
                  color: c.gold,
                ),
              ),
              IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: isPlaying
                      ? accent
                      : accent.withValues(alpha: 0.16),
                  foregroundColor: isPlaying
                      ? (c.isDark ? c.background : Colors.white)
                      : accent,
                ),
                onPressed: () =>
                    _togglePlayNode(node, _surahId, settings.selectedReciterId),
                icon: isPlaying && _isLoadingAudio
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.isDark ? c.background : Colors.white,
                        ),
                      )
                    : Icon(
                        isPlaying ? Icons.stop_rounded : Icons.volume_up_rounded,
                        size: 18,
                      ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Hidden Quiz Placeholder or Visual Sub-Branching Diagram
          if (isHidden)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: accent.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.visibility_rounded, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Text(
                    'سمّع من حفظك ثم اضغط لكشف الآية',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            )
          else ...[
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: c.isDark ? 0.14 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: 0.42)),
                ),
                child: Text(
                  node.branchRoot,
                  textAlign: TextAlign.center,
                  style: AppTypography.quranTextStyle(
                    c,
                    fontSize: compact ? 15 : 17,
                    fontFamily: settings.quranFontFamily.fontFamily,
                  ).copyWith(
                    color: c.isDark ? c.textPrimary : accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (node.subChips.isNotEmpty) ...[
              SizedBox(
                height: 20,
                child: CustomPaint(
                  painter: _SubForkPainter(
                    color: accent.withValues(alpha: 0.78),
                    branches: node.subChips.length.clamp(1, 3),
                  ),
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: node.subChips.map((chip) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: c.isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : c.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Text(
                      chip,
                      textAlign: TextAlign.center,
                      style: AppTypography.quranTextStyle(
                        c,
                        fontSize: compact ? 14 : 16,
                        fontFamily: settings.quranFontFamily.fontFamily,
                      ).copyWith(color: c.textPrimary),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],

          const SizedBox(height: 10),

          // Story / Tafsir Hint (always visible even in Quiz mode)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.gold.withValues(alpha: c.isDark ? 0.10 : 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.gold.withValues(alpha: 0.24)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline_rounded, size: 17, color: c.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    node.explanation,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: c.textBody,
                          height: 1.5,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _viewToggleBtn(
    TarteelPalette c, {
    required String tooltip,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: selected ? c.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            size: 18,
            color: selected ? Colors.white : c.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _StemArrowPainter extends CustomPainter {
  final Color color;
  const _StemArrowPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height - 2), paint);
    final path = Path()
      ..moveTo(cx - 5, size.height - 7)
      ..lineTo(cx, size.height - 1)
      ..lineTo(cx + 5, size.height - 7);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _StemArrowPainter old) => old.color != color;
}

class _BranchSpinePainter extends CustomPainter {
  final Color color;
  final bool isLast;

  const _BranchSpinePainter({required this.color, required this.isLast});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    final nodeY = size.height * 0.16;

    canvas.drawLine(
      Offset(cx, 0),
      Offset(cx, isLast ? nodeY : size.height),
      paint,
    );
    canvas.drawLine(Offset(cx, nodeY), Offset(0, nodeY), paint);
  }

  @override
  bool shouldRepaint(covariant _BranchSpinePainter old) =>
      old.color != color || old.isLast != isLast;
}

class _SubForkPainter extends CustomPainter {
  final Color color;
  final int branches;

  const _SubForkPainter({required this.color, required this.branches});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    final midY = size.height * 0.48;

    canvas.drawLine(Offset(cx, 0), Offset(cx, midY), paint);

    if (branches == 1) {
      canvas.drawLine(Offset(cx, midY), Offset(cx, size.height - 2), paint);
      _drawTip(canvas, cx, size.height - 1, paint);
      return;
    }

    final span = branches == 2 ? size.width * 0.24 : size.width * 0.34;
    final leftX = cx - span;
    final rightX = cx + span;

    canvas.drawLine(Offset(leftX, midY), Offset(rightX, midY), paint);
    canvas.drawLine(Offset(leftX, midY), Offset(leftX, size.height - 2), paint);
    _drawTip(canvas, leftX, size.height - 1, paint);

    canvas.drawLine(
      Offset(rightX, midY),
      Offset(rightX, size.height - 2),
      paint,
    );
    _drawTip(canvas, rightX, size.height - 1, paint);

    if (branches >= 3) {
      canvas.drawLine(Offset(cx, midY), Offset(cx, size.height - 2), paint);
      _drawTip(canvas, cx, size.height - 1, paint);
    }
  }

  void _drawTip(Canvas canvas, double x, double y, Paint paint) {
    final path = Path()
      ..moveTo(x - 3.5, y - 4)
      ..lineTo(x, y)
      ..lineTo(x + 3.5, y - 4);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SubForkPainter old) =>
      old.color != color || old.branches != branches;
}

class _BlueprintGridPainter extends CustomPainter {
  final Color lineColor;
  const _BlueprintGridPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 0.7;

    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BlueprintGridPainter old) =>
      old.lineColor != lineColor;
}
