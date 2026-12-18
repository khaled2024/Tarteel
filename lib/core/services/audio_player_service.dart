import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/database_providers.dart';
import 'settings_service.dart';

/// Sets an [AudioSource] with a [MediaItem] tag so every [AudioPlayer] in the
/// app works cleanly when `JustAudioBackground` is initialized.
Future<void> setTaggedAudioSource(
  AudioPlayer player,
  String source, {
  required String id,
  required String title,
  String artist = 'ترتيل',
}) async {
  final tag = MediaItem(id: id, album: 'ترتيل', title: title, artist: artist);
  try {
    if (source.startsWith('assets/')) {
      await player.setAudioSource(AudioSource.asset(source, tag: tag));
    } else if (source.startsWith('http')) {
      await player.setAudioSource(AudioSource.uri(Uri.parse(source), tag: tag));
    } else {
      await player.setAudioSource(AudioSource.file(source, tag: tag));
    }
  } catch (_) {
    if (source.startsWith('assets/')) {
      await player.setAsset(source);
    } else if (source.startsWith('http')) {
      await player.setUrl(source);
    } else {
      await player.setFilePath(source);
    }
  }
}

@immutable
class ReciterInfo {
  final String id; // EveryAyah folder key
  final String nameAr;
  final String styleAr;

  const ReciterInfo({
    required this.id,
    required this.nameAr,
    required this.styleAr,
  });
}

const List<ReciterInfo> kReciters = [
  ReciterInfo(
    id: 'Alafasy_128kbps',
    nameAr: 'مشاري راشد العفاسي',
    styleAr: 'تلاوة مرتلة هادئة',
  ),
  ReciterInfo(
    id: 'Husary_128kbps',
    nameAr: 'محمود خليل الحصري',
    styleAr: 'المصحف المرتل المتقن',
  ),
  ReciterInfo(
    id: 'Husary_Muallim_128kbps',
    nameAr: 'محمود خليل الحصري (المعلم)',
    styleAr: 'المصحف المعلم للحفظ والترديد',
  ),
  ReciterInfo(
    id: 'Minshawy_Murattal_128kbps',
    nameAr: 'محمد صديق المنشاوي',
    styleAr: 'تلاوة خاشعة مرتلة',
  ),
  ReciterInfo(
    id: 'Abdul_Basit_Murattal_192kbps',
    nameAr: 'عبد الباسط عبد الصمد',
    styleAr: 'ترتيل عذب',
  ),
  ReciterInfo(
    id: 'MaherAlMuaiqly128kbps',
    nameAr: 'ماهر المعيقلي',
    styleAr: 'تلاوة الحرم المكي',
  ),
];

@immutable
class QuranRadioStation {
  final String id;
  final String titleAr;
  final String subtitleAr;
  final String streamUrl;
  final List<String> fallbackUrls;

  const QuranRadioStation({
    required this.id,
    required this.titleAr,
    required this.subtitleAr,
    required this.streamUrl,
    this.fallbackUrls = const [],
  });
}

const List<QuranRadioStation> kRadioStations = [
  QuranRadioStation(
    id: 'cairo_quran',
    titleAr: 'إذاعة القرآن الكريم من القاهرة',
    subtitleAr:
        'البث المباشر لإذاعة القرآن الكريم المصرية (98.2 FM) على مدار الساعة',
    streamUrl: 'https://radio.xecod.com/station/quran-cairo',
    fallbackUrls: [
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
      'https://n0e.radiojar.com/8s5u5tpdtwzuv',
    ],
  ),
  QuranRadioStation(
    id: 'tarateel',
    titleAr: 'إذاعة تراتيل خاشعة',
    subtitleAr: 'تلاوات قصيرة هادئة تبعث السكينة على مدار الساعة',
    streamUrl: 'https://backup.qurango.net/radio/tarateel',
    fallbackUrls: ['https://qurango.net/radio/tarateel'],
  ),
  QuranRadioStation(
    id: 'husary',
    titleAr: 'إذاعة الشيخ محمود خليل الحصري',
    subtitleAr: 'بث متواصل للمصحف المرتل بأحكام التجويد',
    streamUrl: 'https://backup.qurango.net/radio/mahmoud_khalil_alhussary',
    fallbackUrls: ['https://qurango.net/radio/mahmoud_khalil_alhussary'],
  ),
  QuranRadioStation(
    id: 'minshawi',
    titleAr: 'إذاعة الشيخ محمد صديق المنشاوي',
    subtitleAr: 'خشوع وتدبر على مدار ٢٤ ساعة',
    streamUrl: 'https://backup.qurango.net/radio/mohammed_siddiq_alminshawi',
    fallbackUrls: ['https://qurango.net/radio/mohammed_siddiq_alminshawi'],
  ),
  QuranRadioStation(
    id: 'alafasy',
    titleAr: 'إذاعة الشيخ مشاري العفاسي',
    subtitleAr: 'تلاوات ندية متواصلة',
    streamUrl: 'https://backup.qurango.net/radio/mishary_alafasi',
    fallbackUrls: ['https://qurango.net/radio/mishary_alafasi'],
  ),
  QuranRadioStation(
    id: 'ruqyah_radio',
    titleAr: 'إذاعة آيات السكينة والرقية الشرعية',
    subtitleAr: 'آيات الشفاء والطمأنينة من القرآن الكريم',
    streamUrl: 'https://backup.qurango.net/radio/roqiah',
    fallbackUrls: ['https://qurango.net/radio/roqiah'],
  ),
];

enum TarteelAudioMode {
  idle,
  ayahRecitation,
  muallimRepeat, // Recite & pause for user to repeat after Sheikh
  liveRadio,
}

@immutable
class TarteelAudioState {
  final TarteelAudioMode mode;
  final bool isPlaying;
  final bool isLoading;
  final bool isWaitingForUserRepeat; // Muallim pause phase
  final int repeatPauseSecondsRemaining;
  final int? currentSurahId;
  final String? currentSurahName;
  final int? currentAyahNumber;
  final int? rangeEndAyah;
  final int repeatPerAyahTarget; // 1, 3, or 5
  final int currentAyahRepeatDone;
  final double playbackSpeed;
  final String titleAr;
  final String subtitleAr;
  final DateTime? sleepTimerEndsAt;
  final double? downloadProgress; // null when idle
  final String? errorMessage;

  const TarteelAudioState({
    this.mode = TarteelAudioMode.idle,
    this.isPlaying = false,
    this.isLoading = false,
    this.isWaitingForUserRepeat = false,
    this.repeatPauseSecondsRemaining = 0,
    this.currentSurahId,
    this.currentSurahName,
    this.currentAyahNumber,
    this.rangeEndAyah,
    this.repeatPerAyahTarget = 1,
    this.currentAyahRepeatDone = 0,
    this.playbackSpeed = 1.0,
    this.titleAr = '',
    this.subtitleAr = '',
    this.sleepTimerEndsAt,
    this.downloadProgress,
    this.errorMessage,
  });

  bool get hasActiveSession => mode != TarteelAudioMode.idle;

  TarteelAudioState copyWith({
    TarteelAudioMode? mode,
    bool? isPlaying,
    bool? isLoading,
    bool? isWaitingForUserRepeat,
    int? repeatPauseSecondsRemaining,
    int? currentSurahId,
    String? currentSurahName,
    int? currentAyahNumber,
    int? rangeEndAyah,
    int? repeatPerAyahTarget,
    int? currentAyahRepeatDone,
    double? playbackSpeed,
    String? titleAr,
    String? subtitleAr,
    DateTime? sleepTimerEndsAt,
    bool clearSleepTimer = false,
    double? downloadProgress,
    bool clearDownloadProgress = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TarteelAudioState(
      mode: mode ?? this.mode,
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      isWaitingForUserRepeat:
          isWaitingForUserRepeat ?? this.isWaitingForUserRepeat,
      repeatPauseSecondsRemaining:
          repeatPauseSecondsRemaining ?? this.repeatPauseSecondsRemaining,
      currentSurahId: currentSurahId ?? this.currentSurahId,
      currentSurahName: currentSurahName ?? this.currentSurahName,
      currentAyahNumber: currentAyahNumber ?? this.currentAyahNumber,
      rangeEndAyah: rangeEndAyah ?? this.rangeEndAyah,
      repeatPerAyahTarget: repeatPerAyahTarget ?? this.repeatPerAyahTarget,
      currentAyahRepeatDone:
          currentAyahRepeatDone ?? this.currentAyahRepeatDone,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      titleAr: titleAr ?? this.titleAr,
      subtitleAr: subtitleAr ?? this.subtitleAr,
      sleepTimerEndsAt: clearSleepTimer
          ? null
          : (sleepTimerEndsAt ?? this.sleepTimerEndsAt),
      downloadProgress: clearDownloadProgress
          ? null
          : (downloadProgress ?? this.downloadProgress),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class TarteelAudioController extends Notifier<TarteelAudioState> {
  AudioPlayer? _player;
  final Dio _dio = Dio();
  Timer? _muallimPauseTimer;
  Timer? _sleepTimer;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<int?>? _currentIndexSub;
  int? _playlistStartAyah;
  bool _handlingCompletion = false;
  int _playbackGeneration = 0;

  @override
  TarteelAudioState build() {
    ref.onDispose(() {
      _muallimPauseTimer?.cancel();
      _sleepTimer?.cancel();
      _playerStateSub?.cancel();
      _currentIndexSub?.cancel();
      _player?.dispose();
    });
    return const TarteelAudioState();
  }

  Future<AudioPlayer?> _ensurePlayer() async {
    if (_player != null) return _player;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      final p = AudioPlayer();
      _playerStateSub = p.playerStateStream.listen(
        _onPlayerState,
        onError: (Object _, StackTrace _) {
          if (state.hasActiveSession) {
            state = state.copyWith(
              isLoading: false,
              isPlaying: false,
              errorMessage:
                  'تعذر الاتصال بالبث المباشر حالياً — تحقق من الشبكة.',
            );
          }
        },
      );
      _currentIndexSub = p.currentIndexStream.listen((idx) {
        final startAyah = _playlistStartAyah;
        if (idx == null ||
            startAyah == null ||
            state.mode != TarteelAudioMode.ayahRecitation) {
          return;
        }
        final currentAyah = startAyah + idx;
        if (state.currentAyahNumber != currentAyah) {
          state = state.copyWith(
            currentAyahNumber: currentAyah,
            titleAr:
                'سورة ${state.currentSurahName ?? ''} • الآية $currentAyah',
          );
        }
      });
      _player = p;
      return p;
    } catch (_) {
      return null;
    }
  }

  void _onPlayerState(PlayerState ps) {
    if (ps.processingState == ProcessingState.completed &&
        !_handlingCompletion) {
      _handlingCompletion = true;
      _handleTrackCompleted().whenComplete(() {
        _handlingCompletion = false;
      });
      return;
    }
    if (!state.isWaitingForUserRepeat && state.hasActiveSession) {
      state = state.copyWith(
        isPlaying: ps.playing,
        isLoading:
            ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering,
      );
    }
  }

  static String buildEveryAyahUrl(
    String reciterId,
    int surahId,
    int ayahNumber,
  ) {
    final s = surahId.toString().padLeft(3, '0');
    final a = ayahNumber.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/$reciterId/$s$a.mp3';
  }

  /// Single continuous MP3 file for the entire Surah from mp3quran.net.
  static String? buildFullSurahUrl(String reciterId, int surahId) {
    final s = surahId.toString().padLeft(3, '0');
    return switch (reciterId) {
      'Alafasy_128kbps' => 'https://server8.mp3quran.net/afs/$s.mp3',
      'Husary_128kbps' => 'https://server13.mp3quran.net/husr/$s.mp3',
      'Minshawy_Murattal_128kbps' =>
        'https://server10.mp3quran.net/minsh/$s.mp3',
      'Abdul_Basit_Murattal_192kbps' =>
        'https://server7.mp3quran.net/basit/$s.mp3',
      'MaherAlMuaiqly128kbps' => 'https://server12.mp3quran.net/maher/$s.mp3',
      'Sudais_128kbps' => 'https://server11.mp3quran.net/sds/$s.mp3',
      'Shuraim_128kbps' => 'https://server7.mp3quran.net/shur/$s.mp3',
      'Banna_128kbps' => 'https://server8.mp3quran.net/bna/$s.mp3',
      'Ajmy_128kbps' => 'https://server10.mp3quran.net/ajm/$s.mp3',
      'Ghamdi_128kbps' => 'https://server7.mp3quran.net/s_gmd/$s.mp3',
      'Dosari_128kbps' => 'https://server11.mp3quran.net/yasser/$s.mp3',
      'Fares_128kbps' => 'https://server8.mp3quran.net/frs_a/$s.mp3',
      'KhalidJalil_128kbps' =>
        'https://cdn.mp3quran.net/audio/khalid-jalil/r1/$s.mp3',
      'NasserQatami_128kbps' =>
        'https://cdn.mp3quran.net/audio/nasser-qatami/r1/$s.mp3',
      'WadeeYamani_128kbps' =>
        'https://cdn.mp3quran.net/audio/wadee-yamani/r1/$s.mp3',
      'AbuBakrShatri_128kbps' =>
        'https://cdn.mp3quran.net/audio/abubakr-shatri/r1/$s.mp3',
      'MuhammadAyyub_128kbps' =>
        'https://cdn.mp3quran.net/audio/muhammad-ayyub/r2/$s.mp3',
      'MuhammadJibreel_128kbps' =>
        'https://cdn.mp3quran.net/audio/muhammad-jibreel/r1/$s.mp3',
      'MustafaIsmail_128kbps' =>
        'https://cdn.mp3quran.net/audio/mustafa-ismail/r2/$s.mp3',
      'HaniRifai_128kbps' =>
        'https://cdn.mp3quran.net/audio/hani-rifai/r1/$s.mp3',
      _ => null,
    };
  }

  /// Local cache path for a downloaded full-Surah MP3 file.
  static Future<String> fullSurahLocalPath(
    String reciterId,
    int surahId,
  ) async {
    final dir = await getApplicationDocumentsDirectory();
    final s = surahId.toString().padLeft(3, '0');
    return p.join(dir.path, 'full_surahs', reciterId, '$s.mp3');
  }

  static String _assetKey(String reciterId, int surahId, int ayahNumber) {
    final s = surahId.toString().padLeft(3, '0');
    final a = ayahNumber.toString().padLeft(3, '0');
    return 'audio:$reciterId:$s$a';
  }

  ReciterInfo get _currentReciter {
    final id = ref.read(appSettingsProvider).selectedReciterId;
    return kReciters.firstWhere(
      (r) => r.id == id,
      orElse: () => kReciters.first,
    );
  }

  /// Plays the entire Surah as ONE continuous MP3 track (ideal for background
  /// and lock-screen listening without Ayah-by-Ayah transitions).
  Future<void> playFullSurah({
    required int surahId,
    required String surahName,
    String? overrideReciterId,
    String? overrideReciterName,
  }) async {
    final reciter = _currentReciter;
    final activeReciterId = overrideReciterId ?? reciter.id;
    final activeReciterName = overrideReciterName ?? reciter.nameAr;
    final fullUrl = buildFullSurahUrl(activeReciterId, surahId);
    if (fullUrl == null) {
      // Muallim reciter has no single-file Surah track; use Ayah-by-Ayah.
      await playAyah(surahId: surahId, surahName: surahName, ayahNumber: 1);
      return;
    }

    final gen = ++_playbackGeneration;
    _playlistStartAyah = null;
    _muallimPauseTimer?.cancel();

    state = state.copyWith(
      mode: TarteelAudioMode.ayahRecitation,
      isLoading: true,
      isWaitingForUserRepeat: false,
      repeatPauseSecondsRemaining: 0,
      currentSurahId: surahId,
      currentSurahName: surahName,
      currentAyahNumber: null,
      rangeEndAyah: null,
      repeatPerAyahTarget: 1,
      currentAyahRepeatDone: 0,
      titleAr: 'سورة $surahName كاملة',
      subtitleAr: activeReciterName,
      clearError: true,
    );

    final player = await _ensurePlayer();
    if (gen != _playbackGeneration) return;
    if (player == null) {
      state = state.copyWith(isLoading: false);
      return;
    }

    try {
      await player.stop();
      if (gen != _playbackGeneration) return;
      final localPath = await fullSurahLocalPath(activeReciterId, surahId);
      final localFile = File(localPath);
      final mediaItem = MediaItem(
        id: 'full_surah_${activeReciterId}_$surahId',
        album: 'ترتيل • القرآن الكريم',
        title: 'سورة $surahName كاملة',
        artist: activeReciterName,
      );
      if (await localFile.exists() && await localFile.length() > 10000) {
        await player.setAudioSource(
          AudioSource.file(localPath, tag: mediaItem),
        );
      } else {
        await player.setAudioSource(
          AudioSource.uri(Uri.parse(fullUrl), tag: mediaItem),
          preload: false,
        );
      }
      if (gen != _playbackGeneration) return;
      await player.setSpeed(state.playbackSpeed);
      unawaited(player.play());
    } catch (_) {
      if (gen != _playbackGeneration) return;
      state = state.copyWith(
        isLoading: false,
        isPlaying: false,
        errorMessage: 'تعذر تشغيل السورة — تأكد من الاتصال بالإنترنت.',
      );
    }
  }

  Future<void> playAyah({
    required int surahId,
    required String surahName,
    required int ayahNumber,
    int? endAyahNumber,
    bool muallimMode = false,
    int repeatPerAyah = 1,
  }) async {
    final gen = ++_playbackGeneration;
    _muallimPauseTimer?.cancel();
    final contentDb = ref.read(contentDatabaseProvider);
    final surah = contentDb.getSurahById(surahId);
    final targetEnd = endAyahNumber ?? surah.ayahCount;
    final reciter = _currentReciter;

    state = state.copyWith(
      mode: muallimMode
          ? TarteelAudioMode.muallimRepeat
          : TarteelAudioMode.ayahRecitation,
      isLoading: true,
      isWaitingForUserRepeat: false,
      repeatPauseSecondsRemaining: 0,
      currentSurahId: surahId,
      currentSurahName: surahName,
      currentAyahNumber: ayahNumber,
      rangeEndAyah: targetEnd,
      repeatPerAyahTarget: repeatPerAyah,
      currentAyahRepeatDone: 0,
      titleAr: 'سورة $surahName • الآية $ayahNumber',
      subtitleAr: muallimMode
          ? 'المصحف المعلم • ${reciter.nameAr}'
          : reciter.nameAr,
      clearError: true,
    );

    final player = await _ensurePlayer();
    if (gen != _playbackGeneration) return;
    if (player == null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'مشغل الصوت غير متاح في هذه البيئة',
      );
      return;
    }

    try {
      final userDb = ref.read(userDatabaseProvider);

      if (!muallimMode && repeatPerAyah <= 1 && targetEnd > ayahNumber) {
        // Gapless Surah playlist mode: pre-buffers the next Ayah automatically
        // so background & lock-screen playback never pauses between Ayahs.
        _playlistStartAyah = ayahNumber;
        final sources = <AudioSource>[];
        for (var a = ayahNumber; a <= targetEnd; a++) {
          final key = _assetKey(reciter.id, surahId, a);
          final cachedPath = userDb.getDownloadedAssetPath(key);
          final item = MediaItem(
            id: 'ayah_${reciter.id}_${surahId}_$a',
            album: 'ترتيل • القرآن الكريم',
            title: 'سورة $surahName • الآية $a',
            artist: reciter.nameAr,
          );
          if (cachedPath != null) {
            sources.add(AudioSource.file(cachedPath, tag: item));
          } else {
            final url = buildEveryAyahUrl(reciter.id, surahId, a);
            sources.add(AudioSource.uri(Uri.parse(url), tag: item));
          }
        }
        await player.setAudioSources(sources);
      } else {
        _playlistStartAyah = null;
        final key = _assetKey(reciter.id, surahId, ayahNumber);
        final cachedPath = userDb.getDownloadedAssetPath(key);

        final mediaItem = MediaItem(
          id: 'ayah_${reciter.id}_${surahId}_$ayahNumber',
          album: 'ترتيل • القرآن الكريم',
          title: 'سورة $surahName • الآية $ayahNumber',
          artist: reciter.nameAr,
        );

        if (cachedPath != null) {
          await player.setAudioSource(
            AudioSource.file(cachedPath, tag: mediaItem),
          );
        } else {
          final url = buildEveryAyahUrl(reciter.id, surahId, ayahNumber);
          await player.setAudioSource(
            AudioSource.uri(Uri.parse(url), tag: mediaItem),
          );
        }
      }
      await player.setSpeed(state.playbackSpeed);
      if (gen != _playbackGeneration) return;
      // IMPORTANT: Do NOT await player.play() in just_audio — it resolves only
      // when playback finishes, which would block completion handling for the next ayah!
      unawaited(player.play());
    } catch (_) {
      if (gen != _playbackGeneration) return;
      state = state.copyWith(
        isLoading: false,
        isPlaying: false,
        errorMessage: 'تعذر تشغيل التلاوة — تأكد من الاتصال بالإنترنت أو حمّل السورة للاستماع بدون إنترنت.',
      );
    }
  }

  Future<void> _handleTrackCompleted() async {
    if (!state.hasActiveSession ||
        state.mode == TarteelAudioMode.liveRadio ||
        state.currentSurahId == null ||
        state.currentAyahNumber == null) {
      return;
    }

    if (_playlistStartAyah != null) {
      await stop();
      return;
    }

    if (state.mode == TarteelAudioMode.muallimRepeat) {
      final trackSeconds = (_player?.duration?.inSeconds ?? 5).clamp(4, 22);
      state = state.copyWith(
        isPlaying: false,
        isWaitingForUserRepeat: true,
        repeatPauseSecondsRemaining: trackSeconds,
      );

      _muallimPauseTimer?.cancel();
      _muallimPauseTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        final left = state.repeatPauseSecondsRemaining - 1;
        if (left <= 0) {
          timer.cancel();
          _advanceAfterAyahCycle();
        } else {
          state = state.copyWith(repeatPauseSecondsRemaining: left);
        }
      });
    } else {
      await _advanceAfterAyahCycle();
    }
  }

  Future<void> _advanceAfterAyahCycle() async {
    final doneCount = state.currentAyahRepeatDone + 1;
    final surahId = state.currentSurahId!;
    final surahName = state.currentSurahName ?? '';
    final ayahNum = state.currentAyahNumber!;
    final endAyah = state.rangeEndAyah ?? ayahNum;
    final isMuallim = state.mode == TarteelAudioMode.muallimRepeat;

    if (doneCount < state.repeatPerAyahTarget) {
      state = state.copyWith(
        currentAyahRepeatDone: doneCount,
        isWaitingForUserRepeat: false,
      );
      final player = await _ensurePlayer();
      await player?.seek(Duration.zero);
      if (player != null) unawaited(player.play());
      return;
    }

    if (ayahNum < endAyah) {
      await playAyah(
        surahId: surahId,
        surahName: surahName,
        ayahNumber: ayahNum + 1,
        endAyahNumber: endAyah,
        muallimMode: isMuallim,
        repeatPerAyah: state.repeatPerAyahTarget,
      );
    } else {
      await stop();
    }
  }

  Future<void> playRadio(QuranRadioStation station) async {
    final gen = ++_playbackGeneration;
    _playlistStartAyah = null;
    _muallimPauseTimer?.cancel();
    state = state.copyWith(
      mode: TarteelAudioMode.liveRadio,
      isLoading: true,
      isWaitingForUserRepeat: false,
      titleAr: station.titleAr,
      subtitleAr: station.subtitleAr,
      clearError: true,
    );

    final player = await _ensurePlayer();
    if (gen != _playbackGeneration) return;
    if (player == null) {
      state = state.copyWith(isLoading: false);
      return;
    }

    final candidates = <String>[station.streamUrl, ...station.fallbackUrls];

    try {
      await player.stop();
    } catch (_) {}

    for (final url in candidates) {
      if (gen != _playbackGeneration) return;
      try {
        // Quick HTTP probe + resolve any 302 redirect so AVPlayer/ExoPlayer
        // connects directly to the live audio/mpeg endpoint.
        String resolvedUrl = url;
        final client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 5);
        try {
          final req = await client.getUrl(Uri.parse(url));
          req.followRedirects = false;
          final res = await req.close().timeout(const Duration(seconds: 5));
          if (res.statusCode >= 300 && res.statusCode < 400) {
            final loc = res.headers.value(HttpHeaders.locationHeader);
            if (loc != null && loc.isNotEmpty) {
              resolvedUrl = Uri.parse(url).resolve(loc).toString();
            }
          } else if (res.statusCode < 200 || res.statusCode >= 400) {
            continue;
          }
        } finally {
          client.close(force: true);
        }

        if (gen != _playbackGeneration) return;
        await player
            .setAudioSource(
              AudioSource.uri(
                Uri.parse(resolvedUrl),
                tag: MediaItem(
                  id: 'radio_${station.id}',
                  album: 'إذاعة ترتيل المباشرة',
                  title: station.titleAr,
                  artist: station.subtitleAr,
                ),
              ),
              preload: true,
            )
            .timeout(const Duration(seconds: 8));
        if (gen != _playbackGeneration) return;
        await player.setSpeed(1.0);
        unawaited(player.play());
        return;
      } catch (_) {
        // Try next mirror URL
      }
    }

    if (gen != _playbackGeneration) return;
    state = state.copyWith(
      isLoading: false,
      isPlaying: false,
      errorMessage: 'تعذر الاتصال بالبث المباشر حالياً — تحقق من الشبكة.',
    );
  }

  Future<void> togglePlayPause() async {
    if (state.isWaitingForUserRepeat) {
      _muallimPauseTimer?.cancel();
      await _advanceAfterAyahCycle();
      return;
    }
    final player = _player;
    if (player == null) return;
    if (player.playing) {
      await player.pause();
    } else {
      unawaited(player.play());
    }
  }

  Future<void> setPlaybackSpeed(double speed) async {
    final clamped = speed.clamp(0.5, 2.5);
    state = state.copyWith(playbackSpeed: clamped);
    try {
      await _player?.setSpeed(clamped);
    } catch (_) {}
  }

  /// Switches seamlessly between Continuous Recitation and Muallim Repeat mode.
  Future<void> switchRecitationStyle({required bool muallimMode}) async {
    if (!state.hasActiveSession || state.mode == TarteelAudioMode.liveRadio) {
      return;
    }
    final reciter = _currentReciter;
    final wasWaiting = state.isWaitingForUserRepeat;
    if (!muallimMode) {
      _muallimPauseTimer?.cancel();
    }
    state = state.copyWith(
      mode: muallimMode
          ? TarteelAudioMode.muallimRepeat
          : TarteelAudioMode.ayahRecitation,
      isWaitingForUserRepeat: muallimMode
          ? state.isWaitingForUserRepeat
          : false,
      repeatPauseSecondsRemaining: muallimMode
          ? state.repeatPauseSecondsRemaining
          : 0,
      repeatPerAyahTarget: muallimMode ? 2 : 1,
      currentAyahRepeatDone: 0,
      subtitleAr: muallimMode
          ? 'المصحف المعلم • ${reciter.nameAr}'
          : reciter.nameAr,
    );
    if (!muallimMode && wasWaiting) {
      await _advanceAfterAyahCycle();
    }
  }

  Future<void> stop() async {
    _playbackGeneration++;
    _playlistStartAyah = null;
    _handlingCompletion = false;
    _muallimPauseTimer?.cancel();
    _sleepTimer?.cancel();
    await _player?.stop();
    state = TarteelAudioState(playbackSpeed: state.playbackSpeed);
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    if (duration == null) {
      state = state.copyWith(clearSleepTimer: true);
      return;
    }
    final endsAt = DateTime.now().add(duration);
    state = state.copyWith(sleepTimerEndsAt: endsAt);
    _sleepTimer = Timer(duration, () {
      stop();
    });
  }

  /// Downloads an entire Surah offline for the active Sheikh with live progress.
  Future<bool> downloadSurahOffline(int surahId) async {
    final contentDb = ref.read(contentDatabaseProvider);
    final userDb = ref.read(userDatabaseProvider);
    final reciter = _currentReciter;
    final surah = contentDb.getSurahById(surahId);

    try {
      final supportDir = await getApplicationSupportDirectory();
      final folder = Directory(
        p.join(supportDir.path, 'audio_cache', reciter.id),
      );
      if (!folder.existsSync()) {
        await folder.create(recursive: true);
      }

      for (var ayah = 1; ayah <= surah.ayahCount; ayah++) {
        final key = _assetKey(reciter.id, surahId, ayah);
        if (userDb.getDownloadedAssetPath(key) == null) {
          final s = surahId.toString().padLeft(3, '0');
          final a = ayah.toString().padLeft(3, '0');
          final targetPath = p.join(folder.path, '$s$a.mp3');
          final url = buildEveryAyahUrl(reciter.id, surahId, ayah);
          await _dio.download(url, targetPath);
          final file = File(targetPath);
          if (file.existsSync()) {
            userDb.registerDownloadedAsset(
              assetKey: key,
              assetType: 'audio',
              localPath: targetPath,
              sizeBytes: file.lengthSync(),
            );
          }
        }
        state = state.copyWith(downloadProgress: ayah / surah.ayahCount);
      }

      state = state.copyWith(clearDownloadProgress: true);
      ref.read(userDataRevisionProvider.notifier).bump();
      return true;
    } catch (_) {
      state = state.copyWith(
        clearDownloadProgress: true,
        errorMessage: 'تعذر إكمال التحميل — تحقق من اتصال الإنترنت.',
      );
      return false;
    }
  }
}

final audioControllerProvider =
    NotifierProvider<TarteelAudioController, TarteelAudioState>(
      TarteelAudioController.new,
    );
