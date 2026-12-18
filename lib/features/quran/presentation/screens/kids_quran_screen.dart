import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/database/models/content_models.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';

class _QuranWord {
  final int position;
  final String text;
  final String audioUrl;

  const _QuranWord({
    required this.position,
    required this.text,
    required this.audioUrl,
  });
}

/// Interactive Kids Quran Word-by-Word Teacher:
/// - Displays an Ayah broken into large, joyful, tappable word cards.
/// - Tapping any word plays that exact word recited by a real Sheikh.
/// - Includes "Play Full Ayah" and "Auto Word-by-Word" buttons + Surah/Ayah navigation.
class KidsQuranScreen extends ConsumerStatefulWidget {
  final int initialSurahId;
  final int initialAyahNumber;

  const KidsQuranScreen({
    super.key,
    this.initialSurahId = 1,
    this.initialAyahNumber = 1,
  });

  @override
  ConsumerState<KidsQuranScreen> createState() => _KidsQuranScreenState();
}

class _KidsQuranScreenState extends ConsumerState<KidsQuranScreen> {
  static final RegExp _waqfOnlyRegex = RegExp(r'^[\u06D6-\u06ED\s]+$');
  static final Map<String, List<_QuranWord>> _wordCache = {};

  late int _surahId = widget.initialSurahId.clamp(1, 114);
  late int _ayahIndex = (widget.initialAyahNumber - 1).clamp(0, 285);

  List<_QuranWord> _words = const [];
  final Set<int> _tappedPositions = {};

  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _playerSub;

  int? _activeWordIndex;
  bool _isPlayingFullAyah = false;
  bool _isAutoSteppingWords = false;
  bool _isLoadingAudio = false;
  int _playbackSessionId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCurrentAyahWords());
  }

  @override
  void dispose() {
    _isAutoSteppingWords = false;
    _playerSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  String _pad3(int n) => n.toString().padLeft(3, '0');

  List<_QuranWord> _localFallbackWords(AyahEntity ayah) {
    final rawTokens = ayah.textUthmani
        .trim()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty && !_waqfOnlyRegex.hasMatch(t))
        .toList();

    final s = _pad3(ayah.surahId);
    final a = _pad3(ayah.ayahNumber);
    return List.generate(rawTokens.length, (idx) {
      final pos = idx + 1;
      return _QuranWord(
        position: pos,
        text: rawTokens[idx],
        audioUrl: 'https://audio.qurancdn.com/wbw/${s}_${a}_${_pad3(pos)}.mp3',
      );
    });
  }

  Future<void> _loadCurrentAyahWords() async {
    final contentDb = ref.read(contentDatabaseProvider);
    final ayahs = contentDb.getAyahsBySurah(_surahId);
    if (ayahs.isEmpty) return;

    final safeIdx = _ayahIndex.clamp(0, ayahs.length - 1);
    final ayah = ayahs[safeIdx];
    final key = '${ayah.surahId}:${ayah.ayahNumber}';

    await _stopAudio();

    final cached = _wordCache[key];
    if (cached != null) {
      if (mounted) {
        setState(() {
          _ayahIndex = safeIdx;
          _words = cached;
          _tappedPositions.clear();
        });
      }
      return;
    }

    // Show local split immediately so UI never waits.
    final fallback = _localFallbackWords(ayah);
    if (mounted) {
      setState(() {
        _ayahIndex = safeIdx;
        _words = fallback;
        _tappedPositions.clear();
      });
    }

    // Refine in background with exact Quran.com word-by-word segmentation.
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(
        Uri.parse(
          'https://api.quran.com/api/v4/verses/by_key/$key?words=true&word_fields=text_uthmani',
        ),
      );
      req.headers.set('User-Agent', 'Tarteel/1.0');
      final res = await req.close();
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final jsonMap = jsonDecode(body) as Map<String, dynamic>;
        final verse = jsonMap['verse'] as Map<String, dynamic>?;
        final rawWords = verse?['words'] as List<dynamic>? ?? const [];

        final parsed = <_QuranWord>[];
        for (final w in rawWords) {
          if (w is! Map<String, dynamic>) continue;
          if (w['char_type_name'] != 'word') continue;
          final audioRel = w['audio_url'] as String?;
          final text = (w['text_uthmani'] ?? w['text'] ?? '').toString().trim();
          final pos = (w['position'] as num?)?.toInt() ?? (parsed.length + 1);
          if (text.isEmpty || audioRel == null || audioRel.isEmpty) continue;
          final fullUrl = audioRel.startsWith('http')
              ? audioRel
              : 'https://audio.qurancdn.com/$audioRel';
          parsed.add(_QuranWord(position: pos, text: text, audioUrl: fullUrl));
        }

        if (parsed.isNotEmpty) {
          _wordCache[key] = parsed;
          if (mounted &&
              _surahId == ayah.surahId &&
              _ayahIndex == safeIdx) {
            setState(() => _words = parsed);
          }
        }
      }
      client.close(force: true);
    } catch (_) {
      // Offline or timeout — local fallback already works.
    }
  }

  Future<AudioPlayer> _ensurePlayer() async {
    if (_player == null) {
      _player = AudioPlayer();
      _playerSub = _player!.playerStateStream.listen(
        (ps) {
          if (!mounted) return;
          if (ps.playing && _isLoadingAudio) {
            setState(() => _isLoadingAudio = false);
          }
          if (ps.processingState == ProcessingState.completed &&
              !_isAutoSteppingWords) {
            setState(() {
              _activeWordIndex = null;
              _isPlayingFullAyah = false;
              _isLoadingAudio = false;
            });
          }
        },
        onError: (Object _, StackTrace _) {
          if (mounted) {
            setState(() {
              _activeWordIndex = null;
              _isPlayingFullAyah = false;
              _isAutoSteppingWords = false;
              _isLoadingAudio = false;
            });
          }
        },
      );
    }
    return _player!;
  }

  Future<void> _stopAudio() async {
    _playbackSessionId++;
    _isAutoSteppingWords = false;
    try {
      await _player?.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _activeWordIndex = null;
        _isPlayingFullAyah = false;
        _isLoadingAudio = false;
      });
    }
  }

  Future<void> _playWordAt(int index) async {
    if (index < 0 || index >= _words.length) return;
    HapticFeedback.lightImpact();

    final session = ++_playbackSessionId;
    final word = _words[index];
    setState(() {
      _isAutoSteppingWords = false;
      _isPlayingFullAyah = false;
      _activeWordIndex = index;
      _isLoadingAudio = true;
      _tappedPositions.add(word.position);
    });

    try {
      final p = await _ensurePlayer();
      await p.stop();
      if (session != _playbackSessionId || !mounted) return;
      await setTaggedAudioSource(
        p,
        word.audioUrl,
        id: 'kids_word_${word.position}_${word.audioUrl.hashCode}',
        title: word.text,
        artist: 'معلم الأطفال',
      );
      if (session != _playbackSessionId || !mounted) return;
      await p.play();
    } catch (_) {
      if (session == _playbackSessionId && mounted) {
        setState(() {
          _activeWordIndex = null;
          _isLoadingAudio = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('تأكد من الاتصال بالإنترنت لسماع نطق الكلمة'),
          ),
        );
      }
    }
  }

  Future<void> _runAutoStepWords() async {
    if (_words.isEmpty) return;
    HapticFeedback.selectionClick();

    final session = ++_playbackSessionId;
    setState(() {
      _isAutoSteppingWords = true;
      _isPlayingFullAyah = false;
    });

    try {
      final p = await _ensurePlayer();
      for (var i = 0; i < _words.length; i++) {
        if (session != _playbackSessionId || !_isAutoSteppingWords || !mounted) {
          return;
        }
        final word = _words[i];
        setState(() {
          _activeWordIndex = i;
          _isLoadingAudio = true;
          _tappedPositions.add(word.position);
        });

        await p.stop();
        if (session != _playbackSessionId || !mounted) return;
        await setTaggedAudioSource(
          p,
          word.audioUrl,
          id: 'kids_auto_${word.position}_${word.audioUrl.hashCode}',
          title: word.text,
          artist: 'معلم الأطفال',
        );
        if (session != _playbackSessionId || !mounted) return;
        setState(() => _isLoadingAudio = false);

        // `await p.play()` resolves strictly when this word finishes playing.
        await p.play();
        if (session != _playbackSessionId || !mounted) return;

        // Short calm pause between words for the child to repeat.
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }

      if (session == _playbackSessionId && mounted) {
        setState(() {
          _isAutoSteppingWords = false;
          _activeWordIndex = null;
          _isLoadingAudio = false;
        });
      }
    } catch (_) {
      if (session == _playbackSessionId && mounted) {
        setState(() {
          _isAutoSteppingWords = false;
          _activeWordIndex = null;
          _isLoadingAudio = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('تأكد من الاتصال بالإنترنت لسماع الكلمات'),
          ),
        );
      }
    }
  }

  Future<void> _toggleFullAyah(AyahEntity ayah, String reciterId) async {
    HapticFeedback.selectionClick();
    if (_isPlayingFullAyah) {
      await _stopAudio();
      return;
    }

    _playbackSessionId++;
    setState(() {
      _isAutoSteppingWords = false;
      _activeWordIndex = null;
      _isPlayingFullAyah = true;
      _isLoadingAudio = true;
    });

    try {
      final p = await _ensurePlayer();
      await p.stop();
      final url = TarteelAudioController.buildEveryAyahUrl(
        reciterId,
        ayah.surahId,
        ayah.ayahNumber,
      );
      await setTaggedAudioSource(
        p,
        url,
        id: 'kids_ayah_${ayah.surahId}_${ayah.ayahNumber}',
        title: 'سورة ${ayah.surahNameAr ?? ''} • الآية ${ayah.ayahNumber}',
      );
      unawaited(p.play());
    } catch (_) {
      if (mounted) {
        setState(() {
          _isPlayingFullAyah = false;
          _isLoadingAudio = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('تأكد من الاتصال بالإنترنت لتشغيل الآية'),
          ),
        );
      }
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
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          expand: false,
          builder: (_, scrollCtrl) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Text(
                    'اختر السورة للتعليم كلمة بكلمة',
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
                        title: Text('سورة ${s.nameAr}'),
                        subtitle: Text(
                          '${ArabicNormalizer.toArabicDigits(s.ayahCount)} آية • ${s.revelationType}',
                        ),
                        trailing: selected
                            ? Icon(Icons.check_circle_rounded, color: c.accent)
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            _surahId = s.id;
                            _ayahIndex = 0;
                          });
                          _loadCurrentAyahWords();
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
    final ayah = ayahs[_ayahIndex.clamp(0, ayahs.length - 1)];

    final allWordsDone =
        _words.isNotEmpty && _tappedPositions.length >= _words.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('معلم الأطفال • كلمة بكلمة'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top Hero Surah & Progress Card ──
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s8,
                AppSpacing.s16,
                AppSpacing.s12,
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
                  borderRadius: BorderRadius.circular(22),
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
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: c.gold.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.menu_book_rounded,
                                    color: c.gold,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'سورة ${surah.nameAr}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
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
                                      'آية ${ArabicNormalizer.toArabicDigits(ayah.ayahNumber)} من ${ArabicNormalizer.toArabicDigits(ayahs.length)}',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        _navSquareBtn(
                          c,
                          tooltip: 'الآية السابقة',
                          icon: Icons.chevron_left_rounded,
                          onTap: _ayahIndex > 0
                              ? () {
                                  setState(() => _ayahIndex--);
                                  _loadCurrentAyahWords();
                                }
                              : null,
                        ),
                        const SizedBox(width: 6),
                        _navSquareBtn(
                          c,
                          tooltip: 'الآية التالية',
                          icon: Icons.chevron_right_rounded,
                          onTap: _ayahIndex < ayahs.length - 1
                              ? () {
                                  setState(() => _ayahIndex++);
                                  _loadCurrentAyahWords();
                                }
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: _words.isEmpty
                                  ? 0
                                  : (_tappedPositions.length / _words.length)
                                      .clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: c.surface.withValues(alpha: 0.7),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                allWordsDone ? c.gold : c.accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                allWordsDone
                                    ? Icons.star_rounded
                                    : Icons.touch_app_rounded,
                                size: 14,
                                color: allWordsDone ? c.gold : c.accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                allWordsDone
                                    ? 'أحسنت!'
                                    : '${ArabicNormalizer.toArabicDigits(_tappedPositions.length)} / ${ArabicNormalizer.toArabicDigits(_words.length)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: allWordsDone ? c.gold : c.accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Framed Tappable Word-by-Word Canvas ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                child: CalmCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s12,
                    vertical: AppSpacing.s16,
                  ),
                  borderColor: c.gold.withValues(alpha: 0.28),
                  child: Column(
                    children: [
                      Text(
                        'اضغط على أي كلمة ليقرأها الشيخ',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 14,
                              alignment: WrapAlignment.center,
                              children: List.generate(_words.length, (i) {
                                final word = _words[i];
                                final isActive = _activeWordIndex == i;
                                final isTapped =
                                    _tappedPositions.contains(word.position);

                                return GestureDetector(
                                  onTap: () => _playWordAt(i),
                                  child: AnimatedScale(
                                    scale: isActive ? 1.08 : 1.0,
                                    duration: const Duration(milliseconds: 180),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isActive
                                            ? c.accent
                                            : isTapped
                                                ? c.goldSoft
                                                : c.surfaceElevated,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: isActive
                                              ? c.accent
                                              : isTapped
                                                  ? c.gold.withValues(alpha: 0.6)
                                                  : c.borderSubtle,
                                          width: isActive ? 2 : 1.2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: isActive
                                                ? c.accent
                                                    .withValues(alpha: 0.28)
                                                : Colors.black
                                                    .withValues(alpha: 0.05),
                                            blurRadius: isActive ? 14 : 4,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (isActive) ...[
                                            const Icon(
                                              Icons.volume_up_rounded,
                                              size: 18,
                                              color: Colors.white,
                                            ),
                                            const SizedBox(width: 6),
                                          ],
                                          Text(
                                            word.text,
                                            style: AppTypography.quranTextStyle(
                                              c,
                                              fontSize: 30,
                                              fontFamily: settings
                                                  .quranFontFamily.fontFamily,
                                            ).copyWith(
                                              color: isActive
                                                  ? Colors.white
                                                  : c.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Bottom Action Controls: Play Full Ayah & Auto Word-by-Word ──
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                AppSpacing.s12,
                AppSpacing.s16,
                AppSpacing.s16,
              ),
              child: CalmCard(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () =>
                            _toggleFullAyah(ayah, settings.selectedReciterId),
                        icon: _isPlayingFullAyah && _isLoadingAudio
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _isPlayingFullAyah
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                        label: Text(
                          _isPlayingFullAyah
                              ? 'إيقاف الآية'
                              : 'تشغيل الآية كاملة',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(
                            color: _isAutoSteppingWords
                                ? c.gold
                                : c.gold.withValues(alpha: 0.45),
                          ),
                          backgroundColor:
                              _isAutoSteppingWords ? c.goldSoft : null,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {
                          if (_isAutoSteppingWords) {
                            _stopAudio();
                          } else {
                            _runAutoStepWords();
                          }
                        },
                        icon: Icon(
                          _isAutoSteppingWords
                              ? Icons.stop_rounded
                              : Icons.record_voice_over_rounded,
                          size: 18,
                          color: c.gold,
                        ),
                        label: Text(
                          _isAutoSteppingWords ? 'إيقاف' : 'كلمة بكلمة',
                          style: TextStyle(
                            color: c.gold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navSquareBtn(
    TarteelPalette c, {
    required String tooltip,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: onTap != null ? c.surface : c.surface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              icon,
              size: 20,
              color: onTap != null
                  ? c.textPrimary
                  : c.textSecondary.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}
