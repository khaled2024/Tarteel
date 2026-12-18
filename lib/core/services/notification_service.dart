import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'audio_player_service.dart';

/// A single entry in the Background Voice & Floating Dhikr library.
typedef FloatingDhikrEntry = ({
  String text,
  String description,
  String category,
  int? surahId,
  int? ayahNumber,
  String assetAudioPath,
  String iosSoundFile,
});

/// Handles Local Notifications (Morning, Evening, Sleep, Friday reminders +
/// quiet-hours-aware background Floating/Voice Dhikr scheduling on iOS & Android)
/// and App Icon Quick Actions.
class NotificationAndShortcutsService {
  NotificationAndShortcutsService._();
  static final NotificationAndShortcutsService instance =
      NotificationAndShortcutsService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Future<void>? _initFuture;
  Future<void> _scheduleQueue = Future<void>.value();

  static const int _bgDhikrBaseId = 1000;
  static const int _bgDhikrCount = 24;

  static const List<FloatingDhikrEntry> kFloatingDhikrEntries = [
    // ── آيات قرآنية كاملة (مطابقة تماماً لصوت الشيخ) ──
    (
      text:
          '﴿ٱلَّذِينَ ءَامَنُوا۟ وَتَطْمَئِنُّ قُلُوبُهُم بِذِكْرِ ٱللَّهِ ۗ أَلَا بِذِكْرِ ٱللَّهِ تَطْمَئِنُّ ٱلْقُلُوبُ﴾',
      description: 'سورة الرعد: ٢٨ • طمأنينة القلب بذكر الله',
      category: 'ayah',
      surahId: 13,
      ayahNumber: 28,
      assetAudioPath: 'assets/audio/dhikr_1.mp3',
      iosSoundFile: 'dhikr_1.caf',
    ),
    (
      text: '﴿فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا﴾',
      description: 'سورة الشرح: ٥ • تذكير باليسر والفرج',
      category: 'ayah',
      surahId: 94,
      ayahNumber: 5,
      assetAudioPath: 'assets/audio/dhikr_2.mp3',
      iosSoundFile: 'dhikr_2.caf',
    ),
    (
      text: '﴿قُلْ هُوَ ٱللَّهُ أَحَدٌ﴾',
      description: 'سورة الإخلاص: ١ • ثلث القرآن وتوحيد الله',
      category: 'ayah',
      surahId: 112,
      ayahNumber: 1,
      assetAudioPath: 'assets/audio/dhikr_3.mp3',
      iosSoundFile: 'dhikr_3.caf',
    ),
    (
      text:
          '﴿إِنَّ ٱللَّهَ وَمَلَٰٓئِكَتَهُۥ يُصَلُّونَ عَلَى ٱلنَّبِىِّ ۚ يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوا۟ صَلُّوا۟ عَلَيْهِ وَسَلِّمُوا۟ تَسْلِيمًا﴾',
      description: 'سورة الأحزاب: ٥٦ • الصلاة والسلام على النبي ﷺ',
      category: 'ayah',
      surahId: 33,
      ayahNumber: 56,
      assetAudioPath: 'assets/audio/dhikr_4.mp3',
      iosSoundFile: 'dhikr_4.caf',
    ),
    (
      text: '﴿ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ﴾',
      description: 'سورة الفاتحة: ٢ • الحمد والثناء على رب العالمين',
      category: 'ayah',
      surahId: 1,
      ayahNumber: 2,
      assetAudioPath: 'assets/audio/dhikr_5.mp3',
      iosSoundFile: 'dhikr_5.caf',
    ),
    (
      text: '﴿فَٱذْكُرُونِىٓ أَذْكُرْكُمْ وَٱشْكُرُوا۟ لِى وَلَا تَكْفُرُونِ﴾',
      description: 'سورة البقرة: ١٥٢ • فضل الذكر والشكر',
      category: 'ayah',
      surahId: 2,
      ayahNumber: 152,
      assetAudioPath: 'assets/audio/dhikr_6.mp3',
      iosSoundFile: 'dhikr_6.caf',
    ),
    (
      text: '﴿إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ﴾',
      description: 'سورة الفاتحة: ٥ • الإخلاص والاستعانة بالله',
      category: 'ayah',
      surahId: 1,
      ayahNumber: 5,
      assetAudioPath: 'assets/audio/dhikr_7.mp3',
      iosSoundFile: 'dhikr_7.caf',
    ),
    (
      text: '﴿ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ﴾',
      description: 'سورة الفاتحة: ٦ • سؤال الله الهداية والثبات',
      category: 'ayah',
      surahId: 1,
      ayahNumber: 6,
      assetAudioPath: 'assets/audio/dhikr_8.mp3',
      iosSoundFile: 'dhikr_8.caf',
    ),
    (
      text: '﴿وَلَسَوْفَ يُعْطِيكَ رَبُّكَ فَتَرْضَىٰٓ﴾',
      description: 'سورة الضحى: ٥ • حسن الظن بالله وعطائه',
      category: 'ayah',
      surahId: 93,
      ayahNumber: 5,
      assetAudioPath: 'assets/audio/dhikr_9.mp3',
      iosSoundFile: 'dhikr_9.caf',
    ),
    (
      text: '﴿إِنَّآ أَعْطَيْنَٰكَ ٱلْكَوْثَرَ﴾',
      description: 'سورة الكوثر: ١ • الخير الكثير والبركة',
      category: 'ayah',
      surahId: 108,
      ayahNumber: 1,
      assetAudioPath: 'assets/audio/dhikr_10.mp3',
      iosSoundFile: 'dhikr_10.caf',
    ),

    // ── أذكار مأثورة (بأصوات شيوخ حقيقية مطابقة تماماً) ──
    (
      text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      description: 'ذكر • حُطّت خطاياه وإن كانت مثل زبد البحر',
      category: 'dhikr',
      surahId: null,
      ayahNumber: null,
      assetAudioPath: 'assets/audio/dhikr_11.mp3',
      iosSoundFile: 'dhikr_11.caf',
    ),
    (
      text: 'بِسْمِ اللَّهِ، تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      description: 'ذكر • التوكل والاستعانة بالله',
      category: 'dhikr',
      surahId: null,
      ayahNumber: null,
      assetAudioPath: 'assets/audio/dhikr_12.mp3',
      iosSoundFile: 'dhikr_12.caf',
    ),
    (
      text: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
      description: 'ذكر • الاستغفار والتوبة',
      category: 'dhikr',
      surahId: null,
      ayahNumber: null,
      assetAudioPath: 'assets/audio/dhikr_13.mp3',
      iosSoundFile: 'dhikr_13.caf',
    ),
    (
      text:
          'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ',
      description: 'ذكر • التسبيح المضاعف المأثور',
      category: 'dhikr',
      surahId: null,
      ayahNumber: null,
      assetAudioPath: 'assets/audio/dhikr_14.mp3',
      iosSoundFile: 'dhikr_14.caf',
    ),
    (
      text:
          'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
      description: 'ذكر • التهليل والتوحيد',
      category: 'dhikr',
      surahId: null,
      ayahNumber: null,
      assetAudioPath: 'assets/audio/dhikr_15.mp3',
      iosSoundFile: 'dhikr_15.caf',
    ),
    (
      text: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ نَبِيِّنَا مُحَمَّدٍ ﷺ',
      description: 'ذكر • الصلاة على النبي ﷺ',
      category: 'dhikr',
      surahId: null,
      ayahNumber: null,
      assetAudioPath: 'assets/audio/dhikr_16.mp3',
      iosSoundFile: 'dhikr_16.caf',
    ),

    // ── أدعية قرآنية كاملة (مطابقة تماماً لصوت الشيخ) ──
    (
      text:
          '﴿رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِن لَّدُنكَ رَحْمَةً ۚ إِنَّكَ أَنتَ ٱلْوَهَّابُ﴾',
      description: 'دعاء • الثبات على الهداية (آل عمران: ٨)',
      category: 'dua',
      surahId: 3,
      ayahNumber: 8,
      assetAudioPath: 'assets/audio/dhikr_17.mp3',
      iosSoundFile: 'dhikr_17.caf',
    ),
    (
      text:
          '﴿رَبِّ ٱجْعَلْنِى مُقِيمَ ٱلصَّلَوٰةِ وَمِن ذُرِّيَّتِى ۚ رَبَّنَا وَتَقَبَّلْ دُعَآءِ﴾',
      description: 'دعاء • المحافظة على الصلاة وصلاح الذرية (إبراهيم: ٤٠)',
      category: 'dua',
      surahId: 14,
      ayahNumber: 40,
      assetAudioPath: 'assets/audio/dhikr_18.mp3',
      iosSoundFile: 'dhikr_18.caf',
    ),
    (
      text:
          '﴿رَبَّنَا ٱغْفِرْ لِى وَلِوَٰلِدَىَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ ٱلْحِسَابُ﴾',
      description: 'دعاء • المغفرة للوالدين وللمؤمنين (إبراهيم: ٤١)',
      category: 'dua',
      surahId: 14,
      ayahNumber: 41,
      assetAudioPath: 'assets/audio/dhikr_19.mp3',
      iosSoundFile: 'dhikr_19.caf',
    ),
    (
      text: '﴿قَالَ رَبِّ ٱشْرَحْ لِى صَدْرِى﴾',
      description: 'دعاء • انشراح الصدر وتيسير الأمر (طه: ٢٥)',
      category: 'dua',
      surahId: 20,
      ayahNumber: 25,
      assetAudioPath: 'assets/audio/dhikr_20.mp3',
      iosSoundFile: 'dhikr_20.caf',
    ),
    (
      text: '﴿وَقُل رَّبِّ ٱغْفِرْ وَٱرْحَمْ وَأَنتَ خَيْرُ ٱلرَّٰحِمِينَ﴾',
      description: 'دعاء • طلب المغفرة والرحمة (المؤمنون: ١١٨)',
      category: 'dua',
      surahId: 23,
      ayahNumber: 118,
      assetAudioPath: 'assets/audio/dhikr_21.mp3',
      iosSoundFile: 'dhikr_21.caf',
    ),
    (
      text:
          '﴿رَبَّنَا وَءَاتِنَا مَا وَعَدتَّنَا عَلَىٰ رُسُلِكَ وَلَا تُخْزِنَا يَوْمَ ٱلْقِيَٰمَةِ ۗ إِنَّكَ لَا تُخْلِفُ ٱلْمِيعَادَ﴾',
      description: 'دعاء • حسن العاقبة والنجاة يوم القيامة (آل عمران: ١٩٤)',
      category: 'dua',
      surahId: 3,
      ayahNumber: 194,
      assetAudioPath: 'assets/audio/dhikr_22.mp3',
      iosSoundFile: 'dhikr_22.caf',
    ),
    (
      text:
          '﴿قَالَا رَبَّنَا ظَلَمْنَآ أَنفُسَنَا وَإِن لَّمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ ٱلْخَٰسِرِينَ﴾',
      description: 'دعاء • التوبة وطلب المغفرة والرحمة (الأعراف: ٢٣)',
      category: 'dua',
      surahId: 7,
      ayahNumber: 23,
      assetAudioPath: 'assets/audio/dhikr_23.mp3',
      iosSoundFile: 'dhikr_23.caf',
    ),
    (
      text:
          '﴿رَّبِّ ٱغْفِرْ لِى وَلِوَٰلِدَىَّ وَلِمَن دَخَلَ بَيْتِىَ مُؤْمِنًۭا وَلِلْمُؤْمِنِينَ وَٱلْمُؤْمِنَٰتِ وَلَا تَزِدِ ٱلظَّٰلِمِينَ إِلَّا تَبَارًۢا﴾',
      description: 'دعاء • جامع للوالدين وأهل البيت والمؤمنين (نوح: ٢٨)',
      category: 'dua',
      surahId: 71,
      ayahNumber: 28,
      assetAudioPath: 'assets/audio/dhikr_24.mp3',
      iosSoundFile: 'dhikr_24.caf',
    ),
  ];

  static const List<String> kCalmFloatingPhrases = [
    '﴿الَّذِينَ آمَنُوا وَتَطْمَئِنُّ قُلُوبُهُم بِذِكْرِ اللَّهِ ۗ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾',
    '﴿فَإِنَّ مَعَ الْعُسْرِ يُسْرًا﴾',
    '﴿قُلْ هُوَ اللَّهُ أَحَدٌ﴾',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ نَبِيِّنَا مُحَمَّدٍ ﷺ',
    '﴿الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ﴾',
  ];

  Future<void> initialize({
    required void Function(String route) onShortcutSelected,
  }) {
    if (_initialized || kIsWeb) return Future.value();
    _initFuture ??= _doInitialize(onShortcutSelected);
    return _initFuture!;
  }

  Future<void> _doInitialize(
    void Function(String route) onShortcutSelected,
  ) async {
    _initialized = true;

    try {
      tzdata.initializeTimeZones();
    } catch (_) {}

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/launcher_icon');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: false,
        requestSoundPermission: true,
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _notifications.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (resp) {
          final payload = resp.payload;
          if (payload != null && payload.isNotEmpty) {
            onShortcutSelected(payload);
          }
        },
      );
    } catch (_) {
      // Safe fallback on desktop/headless test hosts
    }

    // Register App Icon Long-Press Quick Actions (iOS & Android)
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        const quickActions = QuickActions();
        await quickActions.initialize((shortcutType) {
          switch (shortcutType) {
            case 'action_morning_adhkar':
              onShortcutSelected('/adhkar/read/morning');
              break;
            case 'action_evening_adhkar':
              onShortcutSelected('/adhkar/read/evening');
              break;
            case 'action_resume_quran':
              onShortcutSelected('/quran/resume');
              break;
            case 'action_tasbih':
              onShortcutSelected('/tasbih');
              break;
          }
        });

        await quickActions.setShortcutItems(const <ShortcutItem>[
          ShortcutItem(
            type: 'action_morning_adhkar',
            localizedTitle: 'أذكار الصباح',
            icon: 'ic_launcher',
          ),
          ShortcutItem(
            type: 'action_evening_adhkar',
            localizedTitle: 'أذكار المساء',
            icon: 'ic_launcher',
          ),
          ShortcutItem(
            type: 'action_resume_quran',
            localizedTitle: 'استكمال القرآن',
            icon: 'ic_launcher',
          ),
          ShortcutItem(
            type: 'action_tasbih',
            localizedTitle: 'السبحة الهادئة',
            icon: 'ic_launcher',
          ),
        ]);
      } catch (_) {}
    }
  }

  /// Explicitly requests OS notification permissions on iOS & Android 13+.
  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _notifications.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return await ios?.requestPermissions(
              alert: true,
              badge: false,
              sound: true,
            ) ??
            true;
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final notifOk = await android?.requestNotificationsPermission() ?? true;
        await android?.requestExactAlarmsPermission();
        return notifOk;
      }
    } catch (_) {}
    return true;
  }

  /// Checks whether current hour falls outside the user's configured quiet hours.
  static bool isOutsideQuietHours({
    required int currentHour,
    required int quietStartHour,
    required int quietEndHour,
  }) {
    if (quietStartHour == quietEndHour) return true;
    if (quietStartHour > quietEndHour) {
      final inQuiet =
          currentHour >= quietStartHour || currentHour < quietEndHour;
      return !inQuiet;
    } else {
      final inQuiet =
          currentHour >= quietStartHour && currentHour < quietEndHour;
      return !inQuiet;
    }
  }

  /// Schedules upcoming background Dhikr notifications (up to 24 reminders)
  /// so iOS & Android deliver Dhikr banners even when the app is closed.
  Future<void> scheduleBackgroundDhikrReminders({
    required bool enabled,
    required int intervalMinutes,
    bool voiceEnabled = true,
    List<int> enabledIndices = const [0, 1, 2, 3, 4],
    required bool quietHoursEnabled,
    required int quietStartHour,
    required int quietEndHour,
  }) {
    _scheduleQueue = _scheduleQueue.then((_) => _doScheduleBackgroundDhikr(
          enabled: enabled,
          intervalMinutes: intervalMinutes,
          voiceEnabled: voiceEnabled,
          enabledIndices: enabledIndices,
          quietHoursEnabled: quietHoursEnabled,
          quietStartHour: quietStartHour,
          quietEndHour: quietEndHour,
        ));
    return _scheduleQueue;
  }

  Future<void> _doScheduleBackgroundDhikr({
    required bool enabled,
    required int intervalMinutes,
    required bool voiceEnabled,
    required List<int> enabledIndices,
    required bool quietHoursEnabled,
    required int quietStartHour,
    required int quietEndHour,
  }) async {
    if (kIsWeb) return;
    if (_initFuture != null) {
      await _initFuture;
    }
    try {
      for (var i = 0; i < _bgDhikrCount; i++) {
        await _notifications.cancel(id: _bgDhikrBaseId + i);
      }
      if (!enabled) return;

      final activePool = enabledIndices
          .where((i) => i >= 0 && i < kFloatingDhikrEntries.length)
          .toList();
      final pool = activePool.isEmpty ? const [0, 1, 2, 3, 4] : activePool;

      final safeStep = intervalMinutes.clamp(1, 180);
      var scheduledCount = 0;
      var cursorLocal = DateTime.now().add(Duration(minutes: safeStep));
      var offsetMinutes = safeStep;

      for (var attempt = 0;
          attempt < 96 && scheduledCount < _bgDhikrCount;
          attempt++) {
        final allowed = !quietHoursEnabled ||
            isOutsideQuietHours(
              currentHour: cursorLocal.hour,
              quietStartHour: quietStartHour,
              quietEndHour: quietEndHour,
            );
        if (allowed) {
          final entryIdx = pool[scheduledCount % pool.length];
          final entry = kFloatingDhikrEntries[entryIdx];
          final iosSoundName = entry.iosSoundFile;
          final details = NotificationDetails(
            android: const AndroidNotificationDetails(
              'tarteel_calm_dhikr',
              'الأذكار الهادئة',
              channelDescription: 'تذكيرات ذكر هادئة في الخلفية',
              importance: Importance.max,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBanner: true,
              presentSound: voiceEnabled,
              sound: voiceEnabled ? iosSoundName : null,
            ),
          );
          final tzDate = tz.TZDateTime.now(tz.UTC).add(
            Duration(minutes: offsetMinutes),
          );
          try {
            await _notifications.zonedSchedule(
              id: _bgDhikrBaseId + scheduledCount,
              title: 'ترتيل • ذكر هادئ',
              body: entry.text,
              scheduledDate: tzDate,
              notificationDetails: details,
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              payload: '/tasbih',
            );
          } catch (_) {
            await _notifications.zonedSchedule(
              id: _bgDhikrBaseId + scheduledCount,
              title: 'ترتيل • ذكر هادئ',
              body: entry.text,
              scheduledDate: tzDate,
              notificationDetails: details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              payload: '/tasbih',
            );
          }
          scheduledCount++;
        }
        cursorLocal = cursorLocal.add(Duration(minutes: safeStep));
        offsetMinutes += safeStep;
      }
    } catch (_) {}
  }

  Future<void> triggerPreviewDhikrNotification(String phrase) async {
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'tarteel_calm_dhikr',
          'الأذكار الهادئة',
          channelDescription: 'تذكيرات ذكر هادئة تحترم أوقات الصمت',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBanner: true,
          presentSound: true,
        ),
        macOS: DarwinNotificationDetails(presentSound: true),
      );
      await _notifications.show(
        id: 777,
        title: 'ترتيل • ذكر هادئ',
        body: phrase,
        notificationDetails: details,
        payload: '/tasbih',
      );
    } catch (_) {}
  }

  /// Resolves the best audio source for a background Dhikr entry & reciter:
  /// 1. Local downloaded file for custom reciter (offline-safe)
  /// 2. Bundled asset for default reciter (`Alafasy_128kbps`) or non-Quranic Adhkar
  /// 3. Online EveryAyah URL for custom reciter
  static Future<String> resolveBgDhikrAudioSource(
    int entryIndex,
    String reciterId,
  ) async {
    final entry = kFloatingDhikrEntries[entryIndex];
    if (entry.surahId == null ||
        entry.ayahNumber == null ||
        reciterId == 'Alafasy_128kbps') {
      return entry.assetAudioPath;
    }

    if (!kIsWeb) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final file = File(
          p.join(dir.path, 'bg_dhikr_cache', reciterId, 'dhikr_$entryIndex.mp3'),
        );
        if (await file.exists() && await file.length() > 1000) {
          return file.path;
        }
      } catch (_) {}
    }

    return TarteelAudioController.buildEveryAyahUrl(
      reciterId,
      entry.surahId!,
      entry.ayahNumber!,
    );
  }

  static Future<bool> isReciterPackCached(String reciterId) async {
    if (reciterId == 'Alafasy_128kbps') return true;
    if (kIsWeb) return false;
    try {
      final dir = await getApplicationDocumentsDirectory();
      for (var i = 0; i < kFloatingDhikrEntries.length; i++) {
        final entry = kFloatingDhikrEntries[i];
        if (entry.surahId != null && entry.ayahNumber != null) {
          final file = File(
            p.join(dir.path, 'bg_dhikr_cache', reciterId, 'dhikr_$i.mp3'),
          );
          if (!await file.exists()) return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> downloadReciterPack(
    String reciterId, {
    void Function(int done, int total)? onProgress,
  }) async {
    if (reciterId == 'Alafasy_128kbps' || kIsWeb) return true;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final cacheDir =
          Directory(p.join(dir.path, 'bg_dhikr_cache', reciterId));
      await cacheDir.create(recursive: true);

      final quranIndices = <int>[
        for (var i = 0; i < kFloatingDhikrEntries.length; i++)
          if (kFloatingDhikrEntries[i].surahId != null &&
              kFloatingDhikrEntries[i].ayahNumber != null)
            i,
      ];

      final dio = Dio();
      var done = 0;
      for (final idx in quranIndices) {
        final entry = kFloatingDhikrEntries[idx];
        final target = File(p.join(cacheDir.path, 'dhikr_$idx.mp3'));
        if (!await target.exists() || await target.length() < 1000) {
          final url = TarteelAudioController.buildEveryAyahUrl(
            reciterId,
            entry.surahId!,
            entry.ayahNumber!,
          );
          await dio.download(url, target.path);
        }
        done++;
        onProgress?.call(done, quranIndices.length);
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
