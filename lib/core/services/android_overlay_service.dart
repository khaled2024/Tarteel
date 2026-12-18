import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:just_audio/just_audio.dart';

import '../utils/arabic_normalizer.dart';
import 'notification_service.dart';

/// Android-only persistent system floating Dhikr banner over other apps.
/// Runs its background timer, Sheikh audio playback, and resize/flag calls
/// directly inside the `overlayMain` Foreground Service isolate.
class AndroidOverlayService {
  const AndroidOverlayService._();

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> isPermissionGranted() async {
    if (!isSupported) return false;
    try {
      return await FlutterOverlayWindow.isPermissionGranted();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      return await FlutterOverlayWindow.requestPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Starts or updates the persistent Foreground Service (`overlayMain`)
  /// while the app is in the foreground.
  static Future<void> syncBackgroundService({
    required bool enabled,
    required int intervalMinutes,
    required bool voiceEnabled,
    required String reciterId,
    required List<int> enabledIndices,
    required bool quietHoursEnabled,
    required int quietStartHour,
    required int quietEndHour,
    bool floatingTasbihEnabled = true,
    int floatingTasbihIntervalMinutes = 15,
  }) async {
    if (!isSupported) return;
    try {
      final active = await FlutterOverlayWindow.isActive();
      if (!enabled && !floatingTasbihEnabled) {
        if (active) await FlutterOverlayWindow.closeOverlay();
        return;
      }

      final granted = await FlutterOverlayWindow.isPermissionGranted();
      if (!granted) return;

      if (!active) {
        if (WidgetsBinding.instance.lifecycleState !=
            AppLifecycleState.resumed) {
          return;
        }
        await FlutterOverlayWindow.showOverlay(
          alignment: OverlayAlignment.topCenter,
          flag: OverlayFlag.clickThrough,
          visibility: NotificationVisibility.visibilityPublic,
          overlayTitle: 'ترتيل • الأذكار والسبحة العائمة',
          overlayContent: 'تذكير الذكر والسبحة يعمل بهدوء في الخلفية',
          height: 1,
          width: 1,
          enableDrag: false,
        );
        // Secondary FlutterEngine on real Android devices can take 400-1000ms to
        // attach overlayListener, so send config after 450ms and retry at 1200ms.
        await Future<void>.delayed(const Duration(milliseconds: 450));
        await _sendConfig(
          enabled: enabled,
          intervalMinutes: intervalMinutes,
          voiceEnabled: voiceEnabled,
          reciterId: reciterId,
          enabledIndices: enabledIndices,
          quietHoursEnabled: quietHoursEnabled,
          quietStartHour: quietStartHour,
          quietEndHour: quietEndHour,
          floatingTasbihEnabled: floatingTasbihEnabled,
          floatingTasbihIntervalMinutes: floatingTasbihIntervalMinutes,
        );
        await Future<void>.delayed(const Duration(milliseconds: 750));
      }

      await _sendConfig(
        enabled: enabled,
        intervalMinutes: intervalMinutes,
        voiceEnabled: voiceEnabled,
        reciterId: reciterId,
        enabledIndices: enabledIndices,
        quietHoursEnabled: quietHoursEnabled,
        quietStartHour: quietStartHour,
        quietEndHour: quietEndHour,
        floatingTasbihEnabled: floatingTasbihEnabled,
        floatingTasbihIntervalMinutes: floatingTasbihIntervalMinutes,
      );
    } catch (_) {}
  }

  static Future<void> _sendConfig({
    required bool enabled,
    required int intervalMinutes,
    required bool voiceEnabled,
    required String reciterId,
    required List<int> enabledIndices,
    required bool quietHoursEnabled,
    required int quietStartHour,
    required int quietEndHour,
    required bool floatingTasbihEnabled,
    required int floatingTasbihIntervalMinutes,
  }) async {
    await FlutterOverlayWindow.shareData(<String, dynamic>{
      'type': 'config',
      'enabled': enabled,
      'intervalMinutes': intervalMinutes.clamp(1, 180),
      'voiceEnabled': voiceEnabled,
      'reciterId': reciterId,
      'enabledIndices': enabledIndices,
      'quietHoursEnabled': quietHoursEnabled,
      'quietStartHour': quietStartHour,
      'quietEndHour': quietEndHour,
      'floatingTasbihEnabled': floatingTasbihEnabled,
      'floatingTasbihIntervalMinutes':
          floatingTasbihIntervalMinutes.clamp(1, 180),
    });
  }

  /// Immediately displays a Dhikr/Salawat or Floating Tasbih banner over other apps.
  static Future<bool> showBanner({
    required String phrase,
    String? audioUrl,
    bool showTasbih = false,
  }) async {
    if (!isSupported) return false;
    try {
      if (!await FlutterOverlayWindow.isPermissionGranted()) return false;
      if (!await FlutterOverlayWindow.isActive()) return false;
      await FlutterOverlayWindow.shareData(<String, dynamic>{
        'type': 'show',
        'phrase': phrase,
        'audioUrl': audioUrl,
        'showTasbih': showTasbih,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Tells the `overlayMain` isolate whether the main app is currently in foreground
  /// so it only pops up the system overlay when the user is outside the app.
  static Future<void> notifyAppLifecycle(bool isForeground) async {
    if (!isSupported) return;
    try {
      if (await FlutterOverlayWindow.isActive()) {
        await FlutterOverlayWindow.shareData(<String, dynamic>{
          'type': 'lifecycle',
          'isForeground': isForeground,
        });
      }
    } catch (_) {}
  }
}

/// Entry-point required by `flutter_overlay_window` running inside Android's
/// Foreground Service (`OverlayService`) isolate.
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _AndroidFloatingDhikrApp());
}

class _AndroidFloatingDhikrApp extends StatefulWidget {
  const _AndroidFloatingDhikrApp();

  @override
  State<_AndroidFloatingDhikrApp> createState() =>
      _AndroidFloatingDhikrAppState();
}

class _AndroidFloatingDhikrAppState extends State<_AndroidFloatingDhikrApp> {
  String _phrase = '';
  bool _visible = false;
  bool _mainAppInForeground = true;

  bool _dhikrEnabled = true;
  int _intervalMinutes = 30;
  bool _voiceEnabled = true;
  String _reciterId = 'Alafasy_128kbps';
  List<int> _enabledIndices = const [0, 1, 2, 3, 4];
  bool _quietHoursEnabled = false;
  int _quietStartHour = 23;
  int _quietEndHour = 6;
  int _phraseIdx = 0;

  bool _floatingTasbihEnabled = true;
  int _floatingTasbihIntervalMinutes = 15;

  Timer? _bgTimer;
  Timer? _tasbihTimer;
  Timer? _collapseTimer;
  AudioPlayer? _voicePlayer;
  StreamSubscription<PlayerState>? _voiceSub;

  int _tasbihCount = 0;
  static const int _tasbihTarget = 33;
  bool _showTasbihControls = false;
  bool _isTasbihActive = false;
  bool _cycleCompleted = false;

  static const List<String> _tasbihCyclePhrases = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    'اللَّهُ أَكْبَرُ كَبِيرًا',
    'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ نَبِيِّنَا مُحَمَّدٍ ﷺ',
  ];
  int _tasbihPhraseIdx = 0;

  @override
  void initState() {
    super.initState();
    FlutterOverlayWindow.overlayListener.listen(_onMessage);
    _restartBgTimer();
    _restartTasbihTimer();
  }

  @override
  void dispose() {
    _bgTimer?.cancel();
    _tasbihTimer?.cancel();
    _collapseTimer?.cancel();
    _voiceSub?.cancel();
    _voicePlayer?.dispose();
    super.dispose();
  }

  void _onMessage(dynamic event) {
    if (!mounted) return;
    if (event is Map) {
      final type = event['type'];
      if (type == 'config') {
        final nextDhikrEnabled = (event['enabled'] as bool?) ?? true;
        final nextMinutes = (event['intervalMinutes'] as int?) ?? 30;
        _voiceEnabled = (event['voiceEnabled'] as bool?) ?? true;
        _reciterId = (event['reciterId'] as String?) ?? 'Alafasy_128kbps';
        final rawIndices = event['enabledIndices'];
        if (rawIndices is List) {
          final parsed = rawIndices.whereType<int>().toList();
          if (parsed.isNotEmpty) _enabledIndices = parsed;
        }
        _quietHoursEnabled = (event['quietHoursEnabled'] as bool?) ?? false;
        _quietStartHour = (event['quietStartHour'] as int?) ?? 23;
        _quietEndHour = (event['quietEndHour'] as int?) ?? 6;
        if (_dhikrEnabled != nextDhikrEnabled ||
            _intervalMinutes != nextMinutes ||
            _bgTimer == null) {
          _dhikrEnabled = nextDhikrEnabled;
          _intervalMinutes = nextMinutes;
          _restartBgTimer();
        }
        final nextTasbihEnabled =
            (event['floatingTasbihEnabled'] as bool?) ?? true;
        final nextTasbihMins =
            (event['floatingTasbihIntervalMinutes'] as int?) ?? 15;
        if (_floatingTasbihEnabled != nextTasbihEnabled ||
            _floatingTasbihIntervalMinutes != nextTasbihMins ||
            _tasbihTimer == null) {
          _floatingTasbihEnabled = nextTasbihEnabled;
          _floatingTasbihIntervalMinutes = nextTasbihMins;
          _restartTasbihTimer();
        }
      } else if (type == 'lifecycle') {
        _mainAppInForeground = (event['isForeground'] as bool?) ?? true;
        if (_mainAppInForeground && _visible) {
          _collapseBanner();
        }
      } else if (type == 'show') {
        final text = event['phrase'] as String? ?? '';
        final audioUrl = event['audioUrl'] as String?;
        final showTasbih = (event['showTasbih'] as bool?) ?? false;
        if (text.isNotEmpty) {
          _expandBanner(text, audioUrl, showTasbih: showTasbih);
        }
      }
    }
  }

  void _restartBgTimer() {
    _bgTimer?.cancel();
    if (!_dhikrEnabled) return;
    _bgTimer = Timer.periodic(Duration(minutes: _intervalMinutes), (_) async {
      if (_mainAppInForeground) return;
      if (_quietHoursEnabled) {
        final allowed = NotificationAndShortcutsService.isOutsideQuietHours(
          currentHour: DateTime.now().hour,
          quietStartHour: _quietStartHour,
          quietEndHour: _quietEndHour,
        );
        if (!allowed) return;
      }
      final entries = NotificationAndShortcutsService.kFloatingDhikrEntries;
      final validPool = _enabledIndices
          .where((i) => i >= 0 && i < entries.length)
          .toList();
      final pool = validPool.isEmpty ? const [0, 1, 2, 3, 4] : validPool;
      final idx = pool[_phraseIdx % pool.length];
      final entry = entries[idx];
      _phraseIdx++;
      final audioSource =
          await NotificationAndShortcutsService.resolveBgDhikrAudioSource(
        idx,
        _reciterId,
      );
      _expandBanner(
        entry.text,
        audioSource,
        fallbackAssetPath: entry.assetAudioPath,
        showTasbih: false,
      );
    });
  }

  void _restartTasbihTimer() {
    _tasbihTimer?.cancel();
    if (!_floatingTasbihEnabled) return;
    _tasbihTimer = Timer.periodic(
      Duration(minutes: _floatingTasbihIntervalMinutes),
      (_) {
        if (_mainAppInForeground) return;
        if (_quietHoursEnabled) {
          final allowed = NotificationAndShortcutsService.isOutsideQuietHours(
            currentHour: DateTime.now().hour,
            quietStartHour: _quietStartHour,
            quietEndHour: _quietEndHour,
          );
          if (!allowed) return;
        }
        final phrase =
            _tasbihCyclePhrases[_tasbihPhraseIdx % _tasbihCyclePhrases.length];
        _expandBanner(phrase, null, showTasbih: true);
      },
    );
  }

  Future<void> _expandBanner(
    String phrase,
    String? audioUrl, {
    String? fallbackAssetPath,
    bool showTasbih = false,
  }) async {
    try {
      await FlutterOverlayWindow.updateFlag(OverlayFlag.defaultFlag);
      await FlutterOverlayWindow.resizeOverlay(
        WindowSize.matchParent,
        showTasbih ? 400 : 320,
        true,
      );
      if (mounted) {
        setState(() {
          _phrase = phrase;
          _visible = true;
          _showTasbihControls = showTasbih;
          _isTasbihActive = false;
          _cycleCompleted = false;
        });
      }

      if (_voiceEnabled && audioUrl != null) {
        // Safety timeout so banner never sticks if network is offline
        _scheduleCollapse(const Duration(seconds: 30));
        await _playVoice(audioUrl, fallbackAssetPath: fallbackAssetPath);
      } else {
        _scheduleCollapse(const Duration(seconds: 8));
      }
    } catch (_) {
      _scheduleCollapse(const Duration(seconds: 8));
    }
  }

  Future<void> _playVoice(String url, {String? fallbackAssetPath}) async {
    try {
      if (_voicePlayer == null) {
        _voicePlayer = AudioPlayer();
        _voiceSub = _voicePlayer!.playerStateStream.listen(
          (ps) {
            if (ps.processingState == ProcessingState.completed &&
                !_isTasbihActive) {
              _scheduleCollapse(const Duration(milliseconds: 1500));
            }
          },
          onError: (Object _, StackTrace _) {
            if (!_isTasbihActive) {
              _scheduleCollapse(const Duration(seconds: 6));
            }
          },
        );
      }
      await _voicePlayer!.stop();
      if (url.startsWith('assets/')) {
        await _voicePlayer!.setAsset(url);
      } else if (url.startsWith('http')) {
        try {
          await _voicePlayer!.setUrl(url);
        } catch (_) {
          if (fallbackAssetPath != null) {
            await _voicePlayer!.setAsset(fallbackAssetPath);
          } else {
            rethrow;
          }
        }
      } else {
        await _voicePlayer!.setFilePath(url);
      }
      unawaited(_voicePlayer!.play());
    } catch (_) {
      _scheduleCollapse(const Duration(seconds: 6));
    }
  }

  void _scheduleCollapse(Duration delay) {
    _collapseTimer?.cancel();
    _collapseTimer = Timer(delay, _collapseBanner);
  }

  Future<void> _collapseBanner() async {
    _collapseTimer?.cancel();
    try {
      await _voicePlayer?.stop();
    } catch (_) {}
    if (mounted) {
      setState(() => _visible = false);
    }
    try {
      await FlutterOverlayWindow.resizeOverlay(1, 1, false);
      await FlutterOverlayWindow.updateFlag(OverlayFlag.clickThrough);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible || _phrase.isEmpty) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: SizedBox.shrink(),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Material(
        color: Colors.transparent,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF163D34), Color(0xFF0D241F)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xFFD8B37B).withValues(alpha: 0.65),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.34),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFFD8B37B),
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _phrase,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.45,
                              color: Color(0xFFF7F2E8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (_voiceEnabled)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.volume_up_rounded,
                              color: const Color(0xFFD8B37B)
                                  .withValues(alpha: 0.85),
                              size: 16,
                            ),
                          ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: _collapseBanner,
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              color: Color(0xFFA8C2B9),
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_showTasbihControls) ...[
                      const SizedBox(height: 10),
                      // ── Interactive Floating Tasbih Row ──
                      GestureDetector(
                        onTap: _onTasbihTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFD8B37B)
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              // Tactile Tasbih Bead with Progress Ring
                              SizedBox(
                                width: 38,
                                height: 38,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    CircularProgressIndicator(
                                      value: (_tasbihCount / _tasbihTarget)
                                          .clamp(0.0, 1.0),
                                      strokeWidth: 3,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.16),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        Color(0xFFD8B37B),
                                      ),
                                    ),
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Color(0xFFD8B37B),
                                      ),
                                      child: Center(
                                        child: Text(
                                          ArabicNormalizer.toArabicDigits(
                                            _tasbihCount,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0D241F),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _cycleCompleted
                                      ? 'تقبّل الله! اضغط للمتابعة ✓'
                                      : 'اضغط على السبحة للتسبيح (${ArabicNormalizer.toArabicDigits(_tasbihCount)} / ٣٣)',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFFE7DEC8),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: _nextTasbihPhrase,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD8B37B)
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    'تبديل',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFFD8B37B),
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
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onTasbihTap() {
    HapticFeedback.lightImpact();
    _isTasbihActive = true;
    // Keep the floating Tasbih open for 12s after each tap
    _scheduleCollapse(const Duration(seconds: 12));

    setState(() {
      if (_tasbihCount + 1 >= _tasbihTarget) {
        HapticFeedback.mediumImpact();
        _tasbihCount = 0;
        _cycleCompleted = true;
        _tasbihPhraseIdx = (_tasbihPhraseIdx + 1) % _tasbihCyclePhrases.length;
        _phrase = _tasbihCyclePhrases[_tasbihPhraseIdx];
      } else {
        _tasbihCount++;
        _cycleCompleted = false;
      }
    });
  }

  void _nextTasbihPhrase() {
    HapticFeedback.selectionClick();
    _isTasbihActive = true;
    _scheduleCollapse(const Duration(seconds: 12));
    setState(() {
      _tasbihPhraseIdx = (_tasbihPhraseIdx + 1) % _tasbihCyclePhrases.length;
      _phrase = _tasbihCyclePhrases[_tasbihPhraseIdx];
      _tasbihCount = 0;
      _cycleCompleted = false;
    });
  }
}
