import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/services/android_overlay_service.dart';
import '../../../../core/services/audio_player_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';
import '../../../../core/widgets/floating_dhikr_host.dart';

/// Dedicated screen for Background Voice & Floating Dhikr:
/// - Enable/disable background reminders, Sheikh voice, and Quiet Hours
/// - Pick repeat frequency (1, 3, 5, 10, 15, 30, 60 minutes)
/// - Select which exact Dhikrs repeat in the background
/// - Listen/preview any Dhikr's Sheikh voice directly inside the screen
class BackgroundDhikrScreen extends ConsumerStatefulWidget {
  const BackgroundDhikrScreen({super.key});

  @override
  ConsumerState<BackgroundDhikrScreen> createState() =>
      _BackgroundDhikrScreenState();
}

class _BackgroundDhikrScreenState extends ConsumerState<BackgroundDhikrScreen> {
  AudioPlayer? _previewPlayer;
  StreamSubscription<PlayerState>? _previewSub;
  int? _playingIndex;
  bool _isLoadingPreview = false;
  String _selectedCategory = 'all';
  bool _isDownloadingPack = false;
  int _downloadDone = 0;
  int _downloadTotal = 0;
  bool _isPackCached = true;
  String? _checkedReciterId;
  bool _overlayPermissionGranted = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _checkOverlayPermissionOnEnter(),
    );
  }

  Future<void> _checkOverlayPermissionOnEnter() async {
    if (!AndroidOverlayService.isSupported) return;
    final granted = await AndroidOverlayService.isPermissionGranted();
    if (!mounted) return;
    setState(() => _overlayPermissionGranted = granted);
    if (!granted) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('إذن الظهور فوق التطبيقات'),
          content: const Text(
            'لتظهر لك يافطة الأذكار والسبحة العائمة فوق التطبيقات الأخرى وعند فتح الهاتف، يرجى السماح بهذا الإذن.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('لاحقاً'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _requestOverlay(ref.read(appSettingsProvider));
              },
              child: const Text('تفعيل الإذن الآن'),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _previewSub?.cancel();
    _previewPlayer?.dispose();
    super.dispose();
  }

  void _ensureCacheChecked(String reciterId) {
    if (_checkedReciterId == reciterId) return;
    _checkedReciterId = reciterId;
    NotificationAndShortcutsService.isReciterPackCached(reciterId).then((ok) {
      if (mounted && _checkedReciterId == reciterId) {
        setState(() => _isPackCached = ok);
      }
    });
  }

  Future<void> _downloadSelectedReciterPack(String reciterId) async {
    if (_isDownloadingPack) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isDownloadingPack = true;
      _downloadDone = 0;
      _downloadTotal = 18;
    });
    final ok = await NotificationAndShortcutsService.downloadReciterPack(
      reciterId,
      onProgress: (done, total) {
        if (mounted) {
          setState(() {
            _downloadDone = done;
            _downloadTotal = total;
          });
        }
      },
    );
    if (mounted) {
      setState(() {
        _isDownloadingPack = false;
        _isPackCached = ok;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'تم تحميل تلاوات الشيخ للخلفية بدون إنترنت ✓'
                : 'تعذّر التحميل، تأكد من الاتصال بالإنترنت',
          ),
        ),
      );
    }
  }

  Future<void> _toggleListenPreview(int index, String reciterId) async {
    HapticFeedback.selectionClick();
    if (_playingIndex == index) {
      await _previewPlayer?.stop();
      if (mounted) {
        setState(() {
          _playingIndex = null;
          _isLoadingPreview = false;
        });
      }
      return;
    }

    setState(() {
      _playingIndex = index;
      _isLoadingPreview = true;
    });

    try {
      final url =
          await NotificationAndShortcutsService.resolveBgDhikrAudioSource(
            index,
            reciterId,
          );
      if (_previewPlayer == null) {
        _previewPlayer = AudioPlayer();
        _previewSub = _previewPlayer!.playerStateStream.listen(
          (ps) {
            if (!mounted) return;
            if (ps.processingState == ProcessingState.completed) {
              setState(() {
                _playingIndex = null;
                _isLoadingPreview = false;
              });
            } else if (ps.playing) {
              setState(() => _isLoadingPreview = false);
            }
          },
          onError: (Object _, StackTrace _) {
            if (mounted) {
              setState(() {
                _playingIndex = null;
                _isLoadingPreview = false;
              });
            }
          },
        );
      }

      await _previewPlayer!.stop();
      await setTaggedAudioSource(
        _previewPlayer!,
        url,
        id: 'bg_preview_$index',
        title: NotificationAndShortcutsService
            .kFloatingDhikrEntries[index]
            .description,
      );
      unawaited(_previewPlayer!.play());
    } catch (_) {
      if (mounted) {
        setState(() {
          _playingIndex = null;
          _isLoadingPreview = false;
        });
      }
    }
  }

  Future<void> _requestOverlay(AppSettingsState settings) async {
    final granted = await AndroidOverlayService.requestPermission();
    if (mounted) {
      setState(() => _overlayPermissionGranted = granted);
    }
    if (granted) {
      await AndroidOverlayService.syncBackgroundService(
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
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            granted
                ? 'تم تفعيل اليافطة العائمة فوق التطبيقات بنجاح ✓'
                : 'يرجى السماح بالظهور فوق التطبيقات لتعمل اليافطة بالخلفية',
          ),
        ),
      );
    }
  }

  Widget _sectionTitle(BuildContext context, String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.s24,
        bottom: AppSpacing.s12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _optionRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: c.accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final settingsCtrl = ref.read(appSettingsProvider.notifier);
    final entries = NotificationAndShortcutsService.kFloatingDhikrEntries;
    final enabled = settings.floatingDhikrEnabled;
    final selectedCount = settings.enabledBackgroundDhikrIndices.length;
    final mins = settings.floatingDhikrIntervalMinutes;

    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار الصوتية في الخلفية')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s8,
            AppSpacing.s16,
            AppSpacing.s32,
          ),
          children: [
            // ── Hero status card ──
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(AppSpacing.s16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: enabled
                      ? [c.accent.withValues(alpha: 0.35), c.accentSoft]
                      : [c.accentSoft, c.accentSoft],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: enabled
                      ? c.gold.withValues(alpha: 0.5)
                      : c.borderSubtle,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.gold.withValues(alpha: 0.16),
                    ),
                    child: Icon(
                      enabled
                          ? Icons.record_voice_over_rounded
                          : Icons.voice_over_off_rounded,
                      color: c.gold,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          enabled ? 'التذكير مفعّل' : 'التذكير متوقف',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          enabled
                              ? 'كل ${ArabicNormalizer.toArabicDigits(mins)} دقيقة • ${ArabicNormalizer.toArabicDigits(selectedCount)} من ${ArabicNormalizer.toArabicDigits(entries.length)} مختارة'
                              : 'فعّله ليظهر لك ذكر هادئ بصوت الشيخ',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: enabled,
                    onChanged: (v) async {
                      if (v) {
                        await NotificationAndShortcutsService.instance
                            .requestPermissions();
                      }
                      settingsCtrl.updateFloatingDhikr(enabled: v);
                    },
                  ),
                ],
              ),
            ),

            // ── Frequency ──
            _sectionTitle(context, 'التكرار'),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 7,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final m = const [1, 3, 5, 10, 15, 30, 60][i];
                  return ChoiceChip(
                    label: Text(
                      m == 1
                          ? 'كل دقيقة'
                          : 'كل ${ArabicNormalizer.toArabicDigits(m)} د',
                    ),
                    selected: mins == m,
                    onSelected: (_) async {
                      HapticFeedback.selectionClick();
                      await NotificationAndShortcutsService.instance
                          .requestPermissions();
                      settingsCtrl.updateFloatingDhikr(intervalMinutes: m);
                    },
                  );
                },
              ),
            ),

            // ── Options ──
            _sectionTitle(context, 'الخيارات'),
            CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Column(
                children: [
                  _optionRow(
                    context,
                    icon: Icons.volume_up_rounded,
                    title: 'صوت الشيخ',
                    subtitle: 'يُتلى الذكر مع كل تذكير',
                    value: settings.floatingDhikrVoiceEnabled,
                    onChanged: (v) =>
                        settingsCtrl.updateFloatingDhikr(voiceEnabled: v),
                  ),
                  Divider(color: c.borderSubtle, height: 20),
                  _optionRow(
                    context,
                    icon: Icons.bedtime_outlined,
                    title: 'ساعات الصمت',
                    subtitle: 'من ٢٣:٠٠ إلى ٦:٠٠ بدون تذكيرات',
                    value: settings.quietHoursEnabled,
                    onChanged: (v) =>
                        settingsCtrl.updateFloatingDhikr(quietHoursEnabled: v),
                  ),
                  if (AndroidOverlayService.isSupported) ...[
                    Divider(color: c.borderSubtle, height: 20),
                    _optionRow(
                      context,
                      icon: Icons.screen_lock_portrait_rounded,
                      title: 'ذكر عند فتح الهاتف',
                      subtitle:
                          'يظهر ذكر أو صلاة على النبي ﷺ فور فتح قفل الشاشة',
                      value: settings.unlockDhikrEnabled,
                      onChanged: (v) => settingsCtrl.updateFloatingDhikr(
                        unlockDhikrEnabled: v,
                      ),
                    ),
                    Divider(color: c.borderSubtle, height: 20),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _requestOverlay(settings),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: c.goldSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.layers_outlined,
                                color: c.gold,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'إذن الظهور فوق التطبيقات',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _overlayPermissionGranted
                                        ? 'الإذن مفعّل ✓ وتعمل اليافطة بالخلفية'
                                        : 'مطلوب لتعمل اليافطة والسبحة بالخلفية',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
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
                    Divider(color: c.borderSubtle, height: 20),
                    _optionRow(
                      context,
                      icon: Icons.touch_app_rounded,
                      title: 'السبحة العائمة التلقائية',
                      subtitle: 'تظهر تلقائياً بشكل مستقل للتسبيح خارج التطبيق',
                      value: settings.floatingTasbihEnabled,
                      onChanged: (v) => settingsCtrl.updateFloatingDhikr(
                        floatingTasbihEnabled: v,
                      ),
                    ),
                    if (settings.floatingTasbihEnabled) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [5, 10, 15, 30, 60].map((mins) {
                          return ChoiceChip(
                            label: Text(
                              'كل ${ArabicNormalizer.toArabicDigits(mins)} د',
                            ),
                            selected:
                                settings.floatingTasbihIntervalMinutes == mins,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              settingsCtrl.updateFloatingDhikr(
                                floatingTasbihIntervalMinutes: mins,
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final shown = await AndroidOverlayService.showBanner(
                          phrase: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                          showTasbih: true,
                        );
                        if (!shown && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'فعّل التذكير وإذن الظهور فوق التطبيقات أولاً',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.touch_app_rounded, size: 18),
                      label: const Text('تجربة السبحة العائمة الآن (أندرويد)'),
                    ),
                  ],
                ],
              ),
            ),

            // ── Sheikh Selector + Offline Download for All Reciters ──
            Builder(
              builder: (context) {
                _ensureCacheChecked(settings.selectedReciterId);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _sectionTitle(context, 'صوت الشيخ للآيات'),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: kReciters.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final r = kReciters[idx];
                          final selected = settings.selectedReciterId == r.id;
                          return ChoiceChip(
                            label: Text(r.nameAr),
                            selected: selected,
                            selectedColor: c.goldSoft,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              settingsCtrl.setSelectedReciter(r.id);
                              _ensureCacheChecked(r.id);
                            },
                          );
                        },
                      ),
                    ),
                    if (settings.selectedReciterId != 'Alafasy_128kbps') ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _isPackCached || _isDownloadingPack
                            ? null
                            : () => _downloadSelectedReciterPack(
                                settings.selectedReciterId,
                              ),
                        icon: _isDownloadingPack
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: c.accent,
                                ),
                              )
                            : Icon(
                                _isPackCached
                                    ? Icons.check_circle_rounded
                                    : Icons.download_for_offline_outlined,
                                size: 18,
                                color: _isPackCached ? c.accent : c.gold,
                              ),
                        label: Text(
                          _isDownloadingPack
                              ? 'جارٍ التحميل (${ArabicNormalizer.toArabicDigits(_downloadDone)} / ${ArabicNormalizer.toArabicDigits(_downloadTotal)})'
                              : _isPackCached
                              ? 'تلاوات الشيخ محملة وتعمل بدون إنترنت ✓'
                              : 'تحميل تلاوات الشيخ للخلفية بدون إنترنت',
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),

            // ── Library ──
            _sectionTitle(
              context,
              'مكتبة الأذكار',
              trailing: TextButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  final allSelected = selectedCount == entries.length;
                  settingsCtrl.setEnabledBackgroundDhikrIndices(
                    allSelected
                        ? const [0, 1, 2, 3, 4]
                        : List.generate(entries.length, (i) => i),
                  );
                },
                child: Text(
                  selectedCount == entries.length ? 'الافتراضي' : 'تحديد الكل',
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final cat in const [
                    ('all', 'الكل'),
                    ('ayah', 'آيات'),
                    ('dhikr', 'أذكار'),
                    ('dua', 'أدعية'),
                  ])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(cat.$2),
                        selected: _selectedCategory == cat.$1,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCategory = cat.$1);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s12),

            ...List.generate(entries.length, (i) {
              final entry = entries[i];
              if (_selectedCategory != 'all' &&
                  entry.category != _selectedCategory) {
                return const SizedBox.shrink();
              }
              final isSelected = settings.enabledBackgroundDhikrIndices
                  .contains(i);
              final isPlayingThis = _playingIndex == i;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CalmCard(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  borderColor: isSelected
                      ? c.gold.withValues(alpha: 0.5)
                      : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    settingsCtrl.toggleBackgroundDhikrIndex(i);
                  },
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 24,
                        height: 24,
                        margin: const EdgeInsets.only(top: 2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected ? c.accent : Colors.transparent,
                          border: Border.all(
                            color: isSelected ? c.accent : c.borderSubtle,
                            width: 1.6,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.text,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.dhikrTextStyle(
                                c,
                                fontSize: 19,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              entry.description,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: c.gold),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        children: [
                          IconButton.filledTonal(
                            visualDensity: VisualDensity.compact,
                            tooltip: isPlayingThis
                                ? 'إيقاف الصوت'
                                : 'سماع صوت الذكر',
                            style: IconButton.styleFrom(
                              backgroundColor: isPlayingThis
                                  ? c.goldSoft
                                  : c.accentSoft,
                              foregroundColor: isPlayingThis
                                  ? c.gold
                                  : c.accent,
                            ),
                            onPressed: () => _toggleListenPreview(
                              i,
                              settings.selectedReciterId,
                            ),
                            icon: isPlayingThis && _isLoadingPreview
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: c.gold,
                                    ),
                                  )
                                : Icon(
                                    isPlayingThis
                                        ? Icons.stop_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 20,
                                  ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'تجربة اليافطة',
                            onPressed: () async {
                              final src =
                                  await NotificationAndShortcutsService.resolveBgDhikrAudioSource(
                                    i,
                                    settings.selectedReciterId,
                                  );
                              if (!context.mounted) return;
                              ref
                                  .read(floatingDhikrOverlayProvider.notifier)
                                  .showEntry(text: entry.text, audioUrl: src);
                            },
                            icon: Icon(
                              Icons.auto_awesome_outlined,
                              color: c.textSecondary,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
