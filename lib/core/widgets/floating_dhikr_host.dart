import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../app/theme/app_typography.dart';
import '../services/android_overlay_service.dart';
import '../services/audio_player_service.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import 'tarteel_brand_mark.dart';

@immutable
class FloatingDhikrPayload {
  final String text;
  final String? audioUrl;

  const FloatingDhikrPayload({required this.text, this.audioUrl});
}

/// Triggered manually (from Settings preview) or automatically by the periodic timer.
class FloatingDhikrController extends Notifier<FloatingDhikrPayload?> {
  @override
  FloatingDhikrPayload? build() => null;

  void showEntry({required String text, String? audioUrl}) {
    state = FloatingDhikrPayload(text: text, audioUrl: audioUrl);
  }

  void dismiss() {
    state = null;
  }
}

final floatingDhikrOverlayProvider =
    NotifierProvider<FloatingDhikrController, FloatingDhikrPayload?>(
      FloatingDhikrController.new,
    );

/// Global overlay host that runs the real periodic Floating Dhikr timer
/// (starting from 3 minutes and up), optionally respects Quiet Hours,
/// plays the complete matching Sheikh recitation without cutting it off,
/// and renders a guaranteed-visible floating banner at the top of the screen.
class FloatingDhikrOverlayHost extends ConsumerStatefulWidget {
  final Widget child;

  const FloatingDhikrOverlayHost({super.key, required this.child});

  @override
  ConsumerState<FloatingDhikrOverlayHost> createState() =>
      _FloatingDhikrOverlayHostState();
}

class _FloatingDhikrOverlayHostState
    extends ConsumerState<FloatingDhikrOverlayHost>
    with WidgetsBindingObserver {
  Timer? _periodicTimer;
  Timer? _autoHideTimer;
  AudioPlayer? _voicePlayer;
  StreamSubscription<PlayerState>? _voiceStateSub;
  StreamSubscription<dynamic>? _unlockSub;
  int _phraseIndex = 0;
  int _unlockIndex = 0;

  bool? _lastEnabled;
  int? _lastIntervalMinutes;
  bool? _lastVoiceEnabled;
  String? _lastReciterId;
  String? _lastIndicesKey;
  bool? _lastQuietEnabled;
  bool? _lastTasbihEnabled;
  int? _lastTasbihInterval;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenAndroidScreenUnlock();
  }

  void _listenAndroidScreenUnlock() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    const channel = EventChannel('com.tarteel.app/unlock_events');
    _unlockSub = channel.receiveBroadcastStream().listen((event) {
      if (event == 'unlocked') {
        _onPhoneUnlocked();
      }
    }, onError: (Object _) {});
  }

  Future<void> _onPhoneUnlocked() async {
    if (!mounted) return;
    final settings = ref.read(appSettingsProvider);
    if (!settings.unlockDhikrEnabled) return;
    if (settings.quietHoursEnabled) {
      final allowed = NotificationAndShortcutsService.isOutsideQuietHours(
        currentHour: DateTime.now().hour,
        quietStartHour: settings.quietHoursStartHour,
        quietEndHour: settings.quietHoursEndHour,
      );
      if (!allowed) return;
    }

    final entries = NotificationAndShortcutsService.kFloatingDhikrEntries;
    // Prioritize Salawat on the Prophet ﷺ (indices 3 & 15) + user's selected pool
    final pool = <int>{
      3,
      15,
      ...settings.enabledBackgroundDhikrIndices.where(
        (i) => i >= 0 && i < entries.length,
      ),
    }.toList();

    final idx = pool[_unlockIndex % pool.length];
    _unlockIndex++;
    final entry = entries[idx];
    final audioSource =
        await NotificationAndShortcutsService.resolveBgDhikrAudioSource(
          idx,
          settings.selectedReciterId,
        );

    final shownOverlay = await AndroidOverlayService.showBanner(
      phrase: entry.text,
      audioUrl: settings.floatingDhikrVoiceEnabled ? audioSource : null,
    );
    if (!shownOverlay) {
      await NotificationAndShortcutsService.instance
          .triggerPreviewDhikrNotification(entry.text);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isForeground = state == AppLifecycleState.resumed;
    final settings = ref.read(appSettingsProvider);
    AndroidOverlayService.syncBackgroundService(
      enabled: settings.floatingDhikrEnabled,
      intervalMinutes: settings.floatingDhikrIntervalMinutes,
      voiceEnabled: settings.floatingDhikrVoiceEnabled,
      reciterId: settings.selectedReciterId,
      enabledIndices: settings.enabledBackgroundDhikrIndices,
      quietHoursEnabled: settings.quietHoursEnabled,
      quietStartHour: settings.quietHoursStartHour,
      quietEndHour: settings.quietHoursEndHour,
      floatingTasbihEnabled: settings.floatingTasbihEnabled,
      floatingTasbihIntervalMinutes: settings.floatingTasbihIntervalMinutes,
    );
    AndroidOverlayService.notifyAppLifecycle(isForeground);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _periodicTimer?.cancel();
    _autoHideTimer?.cancel();
    _unlockSub?.cancel();
    _voiceStateSub?.cancel();
    _voicePlayer?.dispose();
    super.dispose();
  }

  Future<void> _playSheikhClip(String? audioUrl) async {
    final settings = ref.read(appSettingsProvider);
    // Do not interrupt active Quran or Radio playback
    if (audioUrl == null ||
        !settings.floatingDhikrVoiceEnabled ||
        ref.read(audioControllerProvider).isPlaying) {
      _scheduleAutoHide(const Duration(seconds: 7));
      return;
    }

    // Safety ceiling so the banner never gets stuck if network is offline
    _scheduleAutoHide(const Duration(seconds: 30));

    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      if (_voicePlayer == null) {
        _voicePlayer = AudioPlayer();
        _voiceStateSub = _voicePlayer!.playerStateStream.listen(
          (ps) {
            if (ps.processingState == ProcessingState.completed) {
              // Wait 1.5s after Sheikh finishes so the full verse is never cut off
              _scheduleAutoHide(const Duration(milliseconds: 1500));
            }
          },
          onError: (Object _, StackTrace _) {
            _scheduleAutoHide(const Duration(seconds: 6));
          },
        );
      }

      await _voicePlayer!.stop();
      await setTaggedAudioSource(
        _voicePlayer!,
        audioUrl,
        id: 'floating_dhikr_${audioUrl.hashCode}',
        title: 'ذكر هادئ',
      );
      unawaited(_voicePlayer!.play());
    } catch (_) {
      _scheduleAutoHide(const Duration(seconds: 6));
    }
  }

  void _stopSheikhClip() {
    try {
      _voicePlayer?.stop();
    } catch (_) {}
  }

  void _syncScheduler(AppSettingsState settings) {
    final indicesKey = settings.enabledBackgroundDhikrIndices.join(',');
    if (_lastEnabled == settings.floatingDhikrEnabled &&
        _lastIntervalMinutes == settings.floatingDhikrIntervalMinutes &&
        _lastVoiceEnabled == settings.floatingDhikrVoiceEnabled &&
        _lastReciterId == settings.selectedReciterId &&
        _lastIndicesKey == indicesKey &&
        _lastQuietEnabled == settings.quietHoursEnabled &&
        _lastTasbihEnabled == settings.floatingTasbihEnabled &&
        _lastTasbihInterval == settings.floatingTasbihIntervalMinutes) {
      return;
    }
    _lastEnabled = settings.floatingDhikrEnabled;
    _lastIntervalMinutes = settings.floatingDhikrIntervalMinutes;
    _lastVoiceEnabled = settings.floatingDhikrVoiceEnabled;
    _lastReciterId = settings.selectedReciterId;
    _lastIndicesKey = indicesKey;
    _lastQuietEnabled = settings.quietHoursEnabled;
    _lastTasbihEnabled = settings.floatingTasbihEnabled;
    _lastTasbihInterval = settings.floatingTasbihIntervalMinutes;

    // Keep Android persistent Foreground Service ready while in foreground
    AndroidOverlayService.syncBackgroundService(
      enabled: settings.floatingDhikrEnabled,
      intervalMinutes: settings.floatingDhikrIntervalMinutes,
      voiceEnabled: settings.floatingDhikrVoiceEnabled,
      reciterId: settings.selectedReciterId,
      enabledIndices: settings.enabledBackgroundDhikrIndices,
      quietHoursEnabled: settings.quietHoursEnabled,
      quietStartHour: settings.quietHoursStartHour,
      quietEndHour: settings.quietHoursEndHour,
      floatingTasbihEnabled: settings.floatingTasbihEnabled,
      floatingTasbihIntervalMinutes: settings.floatingTasbihIntervalMinutes,
    );

    // Schedule OS-level background notifications (essential for iOS when closed)
    NotificationAndShortcutsService.instance.scheduleBackgroundDhikrReminders(
      enabled: settings.floatingDhikrEnabled,
      intervalMinutes: settings.floatingDhikrIntervalMinutes,
      voiceEnabled: settings.floatingDhikrVoiceEnabled,
      enabledIndices: settings.enabledBackgroundDhikrIndices,
      quietHoursEnabled: settings.quietHoursEnabled,
      quietStartHour: settings.quietHoursStartHour,
      quietEndHour: settings.quietHoursEndHour,
    );

    _periodicTimer?.cancel();
    if (!settings.floatingDhikrEnabled) return;

    final safeMinutes = settings.floatingDhikrIntervalMinutes.clamp(1, 180);
    _periodicTimer = Timer.periodic(Duration(minutes: safeMinutes), (_) async {
      if (!mounted) return;
      final currentSettings = ref.read(appSettingsProvider);
      if (currentSettings.quietHoursEnabled) {
        final canShow = NotificationAndShortcutsService.isOutsideQuietHours(
          currentHour: DateTime.now().hour,
          quietStartHour: currentSettings.quietHoursStartHour,
          quietEndHour: currentSettings.quietHoursEndHour,
        );
        if (!canShow) return;
      }

      final entries = NotificationAndShortcutsService.kFloatingDhikrEntries;
      final validPool = currentSettings.enabledBackgroundDhikrIndices
          .where((i) => i >= 0 && i < entries.length)
          .toList();
      final pool = validPool.isEmpty ? const [0, 1, 2, 3, 4] : validPool;
      final idx = pool[_phraseIndex % pool.length];
      final entry = entries[idx];
      _phraseIndex++;

      final audioSource =
          await NotificationAndShortcutsService.resolveBgDhikrAudioSource(
            idx,
            currentSettings.selectedReciterId,
          );
      final inForeground =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

      if (inForeground && mounted) {
        // Inside app: show crisp top in-app banner + Sheikh voice.
        // Outside app: iOS uses zonedSchedule (.caf voice) & Android uses overlayMain.
        ref
            .read(floatingDhikrOverlayProvider.notifier)
            .showEntry(text: entry.text, audioUrl: audioSource);
      }
    });
  }

  void _scheduleAutoHide(Duration delay) {
    _autoHideTimer?.cancel();
    _autoHideTimer = Timer(delay, () {
      if (mounted) {
        _stopSheikhClip();
        ref.read(floatingDhikrOverlayProvider.notifier).dismiss();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    _syncScheduler(settings);

    ref.listen<FloatingDhikrPayload?>(floatingDhikrOverlayProvider, (
      prev,
      next,
    ) {
      if (next != null) {
        _playSheikhClip(next.audioUrl);
      } else {
        _autoHideTimer?.cancel();
        _stopSheikhClip();
      }
    });

    final activePayload = ref.watch(floatingDhikrOverlayProvider);
    final topPadding = MediaQuery.paddingOf(context).top;

    return Stack(
      children: [
        widget.child,
        AnimatedPositioned(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          top: activePayload != null ? topPadding + 10 : -220,
          left: 16,
          right: 16,
          child: IgnorePointer(
            ignoring: activePayload == null,
            child: AnimatedOpacity(
              opacity: activePayload != null ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 240),
              child: activePayload == null
                  ? const SizedBox.shrink()
                  : Material(
                      color: Colors.transparent,
                      elevation: 12,
                      shadowColor: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(22),
                      child: GestureDetector(
                        onTap: () => ref
                            .read(floatingDhikrOverlayProvider.notifier)
                            .dismiss(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF163D34), Color(0xFF0D241F)],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: const Color(0xFFD8B37B)
                                  .withValues(alpha: 0.52),
                            ),
                          ),
                          child: Row(
                            children: [
                              const TarteelBrandMark(
                                size: 32,
                                withContainer: false,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  activePayload.text,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.quranFont,
                                    fontSize: 18,
                                    height: 1.7,
                                    color: Color(0xFFF7F2E8),
                                  ),
                                ),
                              ),
                              if (settings.floatingDhikrVoiceEnabled)
                                Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: Icon(
                                    Icons.volume_up_rounded,
                                    color: const Color(0xFFD8B37B)
                                        .withValues(alpha: 0.85),
                                    size: 18,
                                  ),
                                ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => ref
                                    .read(floatingDhikrOverlayProvider.notifier)
                                    .dismiss(),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Color(0xFFA8C2B9),
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
