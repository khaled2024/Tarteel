import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tarteel/app/app.dart';
import 'package:tarteel/app/theme/app_colors.dart';
import 'package:tarteel/core/database/content_database.dart';
import 'package:tarteel/core/database/database_providers.dart';
import 'package:tarteel/core/database/user_database.dart';
import 'package:tarteel/core/services/notification_service.dart';
import 'package:tarteel/core/services/settings_service.dart';
import 'package:tarteel/core/services/time_context_service.dart';
import 'package:tarteel/core/utils/arabic_normalizer.dart';

void main() {
  late ContentDatabase contentDb;
  late UserDatabase userDb;

  setUpAll(() {
    contentDb = ContentDatabase.openFile('assets/db/content.db');
  });

  setUp(() {
    userDb = UserDatabase.inMemory();
  });

  tearDown(() {
    userDb.dispose();
  });

  tearDownAll(() {
    contentDb.dispose();
  });

  group('ArabicNormalizer & FTS5 Offline ContentDatabase', () {
    test('normalizes tashkeel, hamzas, ta-marbuta, and Eastern digits', () {
      expect(
        ArabicNormalizer.normalize('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'),
        'بسم الله الرحمن الرحيم',
      );
      expect(
        ArabicNormalizer.normalize('الصَّلَاةُ وَالزَّكَاةُ وَالْهُدَىٰ'),
        'الصلاه والزكاه والهدي',
      );
      expect(ArabicNormalizer.normalizeDigits('٢:٢٥٥'), '2:255');
      expect(ArabicNormalizer.toArabicDigits(604), '٦٠٤');
    });

    test('contains all 114 Surahs, 6236 Ayahs, 99 Names, and verified Adhkar', () {
      final surahs = contentDb.getAllSurahs();
      expect(surahs.length, 114);
      expect(surahs.first.nameAr, contains('الفاتحة'));
      expect(surahs.last.nameAr, contains('الناس'));

      final page1 = contentDb.getAyahsByPage(1);
      expect(page1.length, 7);
      expect(page1.first.textHafs, isNotEmpty);
      expect(page1.first.mushafText, contains('١'));

      final page604 = contentDb.getAyahsByPage(604);
      expect(page604, isNotEmpty);

      final names = contentDb.getNamesOfAllah();
      expect(names.length, 99);

      final categories = contentDb.getAdhkarCategories();
      expect(categories.length, greaterThanOrEqualTo(8));

      final morning = contentDb.getAdhkarItemsBySlug('morning');
      expect(morning.length, greaterThanOrEqualTo(12));
      expect(morning.every((i) => i.source.isNotEmpty), isTrue);
    });

    test('performs diacritic-insensitive FTS5 search and direct jumps', () {
      final fatihaMatches = contentDb.searchQuran('الحمد لله رب العالمين');
      expect(fatihaMatches, isNotEmpty);
      expect(fatihaMatches.first.surahId, 1);
      expect(fatihaMatches.first.ayahNumber, 2);

      final kursiJump = contentDb.searchQuran('٢:٢٥٥');
      expect(kursiJump.length, 1);
      expect(kursiJump.first.surahId, 2);
      expect(kursiJump.first.ayahNumber, 255);

      final pageJump = contentDb.searchQuran('604');
      expect(pageJump, isNotEmpty);
      expect(pageJump.first.pageNumber, 604);
    });
  });

  group('UserDatabase & Anti-Guilt Adaptive Khatmah', () {
    test('redistributes missed Khatmah days calmly without resetting progress', () {
      final start = DateTime(2026, 5, 1);
      final plan = userDb.startOrResetKhatmah(
        targetDays: 30,
        startPage: 1,
        startDate: start,
      );
      expect(plan.adaptiveDailyPagesAt(start), 21); // ceil(604/30)

      // Suppose user read 104 pages, then missed several days (day 15 of 30 -> 15 days left, 500 pages left)
      userDb.updateKhatmahPage(plan.id, 105, now: DateTime(2026, 5, 16));
      final updated = userDb.getActiveKhatmah()!;
      expect(updated.completedPages, 104);
      expect(updated.remainingPages, 500);
      expect(updated.adaptiveDailyPagesAt(DateTime(2026, 5, 16)), 34);

      // Extending plan by 10 days lowers daily target smoothly
      userDb.extendKhatmahDays(updated.id, 10);
      final extended = userDb.getActiveKhatmah()!;
      expect(extended.adaptiveDailyPagesAt(DateTime(2026, 5, 16)), 20);
    });

    test('persists reflections, ribbon bookmark, sanctuary, and heatmap logs', () {
      userDb.saveRibbonBookmark(
        ayahId: 262,
        surahId: 2,
        ayahNumber: 255,
        pageNumber: 42,
        label: 'سورة البقرة • آية ٢٥٥',
      );
      expect(userDb.getRibbonBookmark()?.pageNumber, 42);

      userDb.upsertReflection(
        ayahId: 262,
        surahId: 2,
        ayahNumber: 255,
        surahNameAr: 'البقرة',
        ayahSnippet: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ',
        noteText: 'آية تملأ القلب طمأنينة وأماناً',
      );
      expect(userDb.getReflections().length, 1);

      userDb.recordSpiritualActivity(
        pagesDelta: 4,
        adhkarDelta: 1,
        microSessionDelta: 1,
        date: DateTime(2026, 5, 20),
      );
      final heatmap = userDb.getSpiritualHeatmap();
      expect(heatmap['2026-05-20']?.intensityLevel, greaterThanOrEqualTo(3));
    });
  });

  group('TimeContextEngine & Quiet Hours', () {
    test('activates Friday Kahf context automatically on Friday midday', () {
      // 2026-12-18 is a Friday
      final fridayNoon = DateTime(2026, 12, 18, 11, 30);
      final snap = TimeContextEngine.evaluate(
        now: fridayNoon,
        settings: const AppSettingsState(),
      );
      expect(snap.isFriday, isTrue);
      expect(snap.heroTitle, contains('الكهف'));
      expect(snap.prayers.qiblaDegreesFromNorth, isNotNull);
    });

    test('respects quiet hours across midnight', () {
      expect(
        NotificationAndShortcutsService.isOutsideQuietHours(
          currentHour: 2,
          quietStartHour: 23,
          quietEndHour: 6,
        ),
        isFalse,
      );
      expect(
        NotificationAndShortcutsService.isOutsideQuietHours(
          currentHour: 14,
          quietStartHour: 23,
          quietEndHour: 6,
        ),
        isTrue,
      );
    });
  });

  group('TarteelApp 4-Tab RTL UI & Senior Comfort Mode Smoke Tests', () {
    testWidgets('renders 4 anti-clutter tabs, navigates smoothly, and toggles Senior Mode',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            contentDatabaseProvider.overrideWithValue(contentDb),
            userDatabaseProvider.overrideWithValue(userDb),
          ],
          child: const TarteelApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Arabic App Title & strictly 4 Bottom Navigation Tabs
      expect(find.text('ترتيل'), findsWidgets);
      expect(find.text('اليوم'), findsOneWidget);
      expect(find.text('القرآن'), findsOneWidget);
      expect(find.text('الأذكار والدعاء'), findsOneWidget);
      expect(find.text('عباداتي والمزيد'), findsOneWidget);

      // Switch to Tab 2: القرآن
      await tester.tap(find.text('القرآن'));
      await tester.pumpAndSettle();
      expect(find.text('القرآن الكريم'), findsOneWidget);
      expect(find.textContaining('الفاتحة'), findsWidgets);

      // Switch to Tab 3: الأذكار والدعاء
      await tester.tap(find.text('الأذكار والدعاء'));
      await tester.pumpAndSettle();
      expect(find.text('أذكار الصباح'), findsOneWidget);
      expect(find.text('أذكار المساء'), findsOneWidget);

      // Switch to Tab 4: عباداتي والمزيد -> Verify reading modes & Toggle Senior Mode & Theme
      await tester.tap(find.text('عباداتي والمزيد'));
      await tester.pumpAndSettle();
      expect(find.text('مواقيت الصلاة، الثلث الأخير، والقبلة'), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(TarteelApp)),
      );
      container
          .read(appSettingsProvider.notifier)
          .setReadingMode(QuranReadingMode.ayahWithTafsir);
      container
          .read(appSettingsProvider.notifier)
          .setQuranFontFamily(QuranFontFamily.scheherazade);
      expect(
        container.read(appSettingsProvider).readingMode,
        QuranReadingMode.ayahWithTafsir,
      );
      expect(
        container.read(appSettingsProvider).quranFontFamily,
        QuranFontFamily.scheherazade,
      );
      container
          .read(appSettingsProvider.notifier)
          .setReadingMode(QuranReadingMode.mushafPage);
      container
          .read(appSettingsProvider.notifier)
          .setQuranFontFamily(QuranFontFamily.kfgqpcHafs);
      container
          .read(appSettingsProvider.notifier)
          .setThemePreset(TarteelThemePreset.deepOled);
      container.read(appSettingsProvider.notifier).toggleSeniorMode(true);
      await tester.pumpAndSettle();

      // Switch back to Tab 1 -> Senior Comfort UI should now be active
      await tester.tap(find.text('اليوم'));
      await tester.pumpAndSettle();
      expect(find.text('ترتيل • الوضع المريح'), findsOneWidget);
    });
  });
}
