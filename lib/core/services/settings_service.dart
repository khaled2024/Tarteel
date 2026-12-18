import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/app_colors.dart';

/// Multiple Quran reading modes selectable in Settings & inside the Reader.
enum QuranReadingMode {
  mushafPage(
    'المصحف الورقي',
    'صفحات مصحف المدينة المتصلة بإطار وزخرفة واقعية (٦٠٤ صفحات)',
  ),
  mushafVerticalScroll(
    'المصحف تمرير عمودي',
    'تصفح صفحات المصحف الورقي كاملةً بالتمرير للأعلى والأسفل',
  ),
  continuousSurah(
    'قراءة السورة متصلة',
    'تمرير عمودي مريح للسورة كاملة مع التمرير التلقائي ومعاني الكلمات',
  ),
  ayahWithTafsir(
    'آية وتفسيرها',
    'عرض كل آية مع التفسير الميسر أسفلها مباشرة للتدبر والفهم',
  ),
  focusSingleAyah(
    'آية واحدة للتدبر',
    'تركيز كامل على آية واحدة بخط كبير هادئ وتقليب مريح للعين',
  ),
  hifzBlurTest(
    'وضع الحفظ والاختبار',
    'إخفاء الآيات وكشفها باللمس لاختبار حفظك بدون إنترنت',
  );

  final String labelAr;
  final String descriptionAr;
  const QuranReadingMode(this.labelAr, this.descriptionAr);
}

/// Quranic Mushaf font choices bundled 100% offline.
enum QuranFontFamily {
  kfgqpcHafs('خط مجمع الملك فهد (حفص)', 'KFGQPCHafs'),
  amiriQuran('الخط الأميري القرآني', 'AmiriQuran'),
  scheherazade('خط شهرزاد النسخي', 'ScheherazadeNew');

  final String labelAr;
  final String fontFamily;
  const QuranFontFamily(this.labelAr, this.fontFamily);
}

@immutable
class CityPreset {
  final String nameAr;
  final String countryAr;
  final double latitude;
  final double longitude;
  final String methodKey; // egyptian, umm_al_qura, muslim_world_league, dubai, kuwait, qatar

  const CityPreset({
    required this.nameAr,
    required this.countryAr,
    required this.latitude,
    required this.longitude,
    required this.methodKey,
  });
}

const List<CityPreset> kPresetCities = [
  CityPreset(nameAr: 'مكة المكرمة', countryAr: 'السعودية', latitude: 21.4225, longitude: 39.8262, methodKey: 'umm_al_qura'),
  CityPreset(nameAr: 'المدينة المنورة', countryAr: 'السعودية', latitude: 24.4672, longitude: 39.6111, methodKey: 'umm_al_qura'),
  CityPreset(nameAr: 'القاهرة', countryAr: 'مصر', latitude: 30.0444, longitude: 31.2357, methodKey: 'egyptian'),
  CityPreset(nameAr: 'الإسكندرية', countryAr: 'مصر', latitude: 31.2001, longitude: 29.9187, methodKey: 'egyptian'),
  CityPreset(nameAr: 'الرياض', countryAr: 'السعودية', latitude: 24.7136, longitude: 46.6753, methodKey: 'umm_al_qura'),
  CityPreset(nameAr: 'دبي', countryAr: 'الإمارات', latitude: 25.2048, longitude: 55.2708, methodKey: 'dubai'),
  CityPreset(nameAr: 'الدوحة', countryAr: 'قطر', latitude: 25.2854, longitude: 51.5310, methodKey: 'qatar'),
  CityPreset(nameAr: 'الكويت', countryAr: 'الكويت', latitude: 29.3759, longitude: 47.9774, methodKey: 'kuwait'),
  CityPreset(nameAr: 'عمّان', countryAr: 'الأردن', latitude: 31.9539, longitude: 35.9106, methodKey: 'muslim_world_league'),
  CityPreset(nameAr: 'القدس', countryAr: 'فلسطين', latitude: 31.7767, longitude: 35.2345, methodKey: 'muslim_world_league'),
  CityPreset(nameAr: 'الدار البيضاء', countryAr: 'المغرب', latitude: 33.5731, longitude: -7.5898, methodKey: 'muslim_world_league'),
  CityPreset(nameAr: 'إسطنبول', countryAr: 'تركيا', latitude: 41.0082, longitude: 28.9784, methodKey: 'muslim_world_league'),
];

@immutable
class AppSettingsState {
  final TarteelThemePreset themePreset;
  final bool isSeniorMode;
  final double quranFontSize;
  final QuranReadingMode readingMode;
  final QuranFontFamily quranFontFamily;
  final bool showTajweedColors;
  final bool showSurahThemeBanner;
  final String selectedReciterId;
  final int lastReadSurahId;
  final String lastReadSurahName;
  final int lastReadAyahNumber;
  final int lastReadPage;
  final String cityNameAr;
  final double latitude;
  final double longitude;
  final String calculationMethodKey;
  final bool floatingDhikrEnabled;
  final bool floatingDhikrVoiceEnabled;
  final bool quietHoursEnabled;
  final int floatingDhikrIntervalMinutes;
  final int quietHoursStartHour;
  final int quietHoursEndHour;
  final int qadaaRemainingDays;
  final bool hasCompletedOnboarding;
  final List<int> enabledBackgroundDhikrIndices;
  final bool unlockDhikrEnabled;
  final bool floatingTasbihEnabled;
  final int floatingTasbihIntervalMinutes;

  const AppSettingsState({
    this.themePreset = TarteelThemePreset.warmCream,
    this.isSeniorMode = false,
    this.quranFontSize = 24,
    this.readingMode = QuranReadingMode.mushafPage,
    this.quranFontFamily = QuranFontFamily.kfgqpcHafs,
    this.showTajweedColors = false,
    this.showSurahThemeBanner = false,
    this.selectedReciterId = 'Alafasy_128kbps',
    this.lastReadSurahId = 1,
    this.lastReadSurahName = 'الفاتحة',
    this.lastReadAyahNumber = 1,
    this.lastReadPage = 1,
    this.cityNameAr = 'مكة المكرمة',
    this.latitude = 21.4225,
    this.longitude = 39.8262,
    this.calculationMethodKey = 'umm_al_qura',
    this.floatingDhikrEnabled = true,
    this.floatingDhikrVoiceEnabled = true,
    this.quietHoursEnabled = false,
    this.floatingDhikrIntervalMinutes = 30,
    this.quietHoursStartHour = 23,
    this.quietHoursEndHour = 6,
    this.qadaaRemainingDays = 0,
    this.hasCompletedOnboarding = false,
    this.enabledBackgroundDhikrIndices = const [0, 1, 2, 3, 4],
    this.unlockDhikrEnabled = true,
    this.floatingTasbihEnabled = true,
    this.floatingTasbihIntervalMinutes = 15,
  });

  AppSettingsState copyWith({
    TarteelThemePreset? themePreset,
    bool? isSeniorMode,
    double? quranFontSize,
    QuranReadingMode? readingMode,
    QuranFontFamily? quranFontFamily,
    bool? showTajweedColors,
    bool? showSurahThemeBanner,
    String? selectedReciterId,
    int? lastReadSurahId,
    String? lastReadSurahName,
    int? lastReadAyahNumber,
    int? lastReadPage,
    String? cityNameAr,
    double? latitude,
    double? longitude,
    String? calculationMethodKey,
    bool? floatingDhikrEnabled,
    bool? floatingDhikrVoiceEnabled,
    bool? quietHoursEnabled,
    int? floatingDhikrIntervalMinutes,
    int? quietHoursStartHour,
    int? quietHoursEndHour,
    int? qadaaRemainingDays,
    bool? hasCompletedOnboarding,
    List<int>? enabledBackgroundDhikrIndices,
    bool? unlockDhikrEnabled,
    bool? floatingTasbihEnabled,
    int? floatingTasbihIntervalMinutes,
  }) {
    return AppSettingsState(
      themePreset: themePreset ?? this.themePreset,
      isSeniorMode: isSeniorMode ?? this.isSeniorMode,
      quranFontSize: quranFontSize ?? this.quranFontSize,
      readingMode: readingMode ?? this.readingMode,
      quranFontFamily: quranFontFamily ?? this.quranFontFamily,
      showTajweedColors: showTajweedColors ?? this.showTajweedColors,
      showSurahThemeBanner: showSurahThemeBanner ?? this.showSurahThemeBanner,
      selectedReciterId: selectedReciterId ?? this.selectedReciterId,
      lastReadSurahId: lastReadSurahId ?? this.lastReadSurahId,
      lastReadSurahName: lastReadSurahName ?? this.lastReadSurahName,
      lastReadAyahNumber: lastReadAyahNumber ?? this.lastReadAyahNumber,
      lastReadPage: lastReadPage ?? this.lastReadPage,
      cityNameAr: cityNameAr ?? this.cityNameAr,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      calculationMethodKey: calculationMethodKey ?? this.calculationMethodKey,
      floatingDhikrEnabled: floatingDhikrEnabled ?? this.floatingDhikrEnabled,
      floatingDhikrVoiceEnabled:
          floatingDhikrVoiceEnabled ?? this.floatingDhikrVoiceEnabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      floatingDhikrIntervalMinutes:
          floatingDhikrIntervalMinutes ?? this.floatingDhikrIntervalMinutes,
      quietHoursStartHour: quietHoursStartHour ?? this.quietHoursStartHour,
      quietHoursEndHour: quietHoursEndHour ?? this.quietHoursEndHour,
      qadaaRemainingDays: qadaaRemainingDays ?? this.qadaaRemainingDays,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      enabledBackgroundDhikrIndices:
          enabledBackgroundDhikrIndices ?? this.enabledBackgroundDhikrIndices,
      unlockDhikrEnabled: unlockDhikrEnabled ?? this.unlockDhikrEnabled,
      floatingTasbihEnabled:
          floatingTasbihEnabled ?? this.floatingTasbihEnabled,
      floatingTasbihIntervalMinutes:
          floatingTasbihIntervalMinutes ?? this.floatingTasbihIntervalMinutes,
    );
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  @override
  AppSettingsState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    if (prefs == null) return const AppSettingsState();

    final presetName = prefs.getString('theme_preset');
    final preset = TarteelThemePreset.values.firstWhere(
      (e) => e.name == presetName,
      orElse: () => TarteelThemePreset.warmCream,
    );

    final modeName = prefs.getString('reading_mode');
    final readingMode = QuranReadingMode.values.firstWhere(
      (e) => e.name == modeName,
      orElse: () => QuranReadingMode.mushafPage,
    );

    final fontName = prefs.getString('quran_font_family');
    final fontFamily = QuranFontFamily.values.firstWhere(
      (e) => e.name == fontName,
      orElse: () => QuranFontFamily.kfgqpcHafs,
    );

    return AppSettingsState(
      themePreset: preset,
      isSeniorMode: prefs.getBool('senior_mode') ?? false,
      quranFontSize: prefs.getDouble('quran_font_size') ?? 24,
      readingMode: readingMode,
      quranFontFamily: fontFamily,
      showTajweedColors: prefs.getBool('show_tajweed') ?? false,
      showSurahThemeBanner: prefs.getBool('show_surah_theme_banner') ?? false,
      selectedReciterId:
          prefs.getString('reciter_id') ?? 'Alafasy_128kbps',
      lastReadSurahId: prefs.getInt('last_surah_id') ?? 1,
      lastReadSurahName: prefs.getString('last_surah_name') ?? 'الفاتحة',
      lastReadAyahNumber: prefs.getInt('last_ayah_num') ?? 1,
      lastReadPage: prefs.getInt('last_page') ?? 1,
      cityNameAr: prefs.getString('city_name_ar') ?? 'مكة المكرمة',
      latitude: prefs.getDouble('latitude') ?? 21.4225,
      longitude: prefs.getDouble('longitude') ?? 39.8262,
      calculationMethodKey:
          prefs.getString('calc_method') ?? 'umm_al_qura',
      floatingDhikrEnabled: prefs.getBool('floating_dhikr') ?? true,
      floatingDhikrVoiceEnabled: prefs.getBool('floating_dhikr_voice') ?? true,
      quietHoursEnabled: prefs.getBool('quiet_hours_enabled') ?? false,
      floatingDhikrIntervalMinutes:
          prefs.getInt('floating_interval') ?? 30,
      quietHoursStartHour: prefs.getInt('quiet_start') ?? 23,
      quietHoursEndHour: prefs.getInt('quiet_end') ?? 6,
      qadaaRemainingDays: prefs.getInt('qadaa_remaining') ?? 0,
      hasCompletedOnboarding: prefs.getBool('has_completed_onboarding') ?? false,
      enabledBackgroundDhikrIndices: _parseDhikrIndices(
        prefs.getStringList('enabled_bg_dhikr_indices'),
      ),
      unlockDhikrEnabled: prefs.getBool('unlock_dhikr_enabled') ?? true,
      floatingTasbihEnabled:
          prefs.getBool('floating_tasbih_enabled') ?? true,
      floatingTasbihIntervalMinutes:
          prefs.getInt('floating_tasbih_interval') ?? 15,
    );
  }

  static List<int> _parseDhikrIndices(List<String>? raw) {
    if (raw == null || raw.isEmpty) return const [0, 1, 2, 3, 4];
    final parsed = raw.map(int.tryParse).whereType<int>().toList();
    return parsed.isEmpty ? const [0, 1, 2, 3, 4] : parsed;
  }

  SharedPreferences? get _prefs => ref.read(sharedPreferencesProvider);

  void setThemePreset(TarteelThemePreset preset) {
    state = state.copyWith(themePreset: preset);
    _prefs?.setString('theme_preset', preset.name);
  }

  void toggleSeniorMode([bool? enabled]) {
    final next = enabled ?? !state.isSeniorMode;
    state = state.copyWith(isSeniorMode: next);
    _prefs?.setBool('senior_mode', next);
  }

  void setQuranFontSize(double size) {
    final clamped = size.clamp(18.0, 42.0);
    state = state.copyWith(quranFontSize: clamped);
    _prefs?.setDouble('quran_font_size', clamped);
  }

  void setReadingMode(QuranReadingMode mode) {
    state = state.copyWith(readingMode: mode);
    _prefs?.setString('reading_mode', mode.name);
  }

  void setQuranFontFamily(QuranFontFamily family) {
    state = state.copyWith(quranFontFamily: family);
    _prefs?.setString('quran_font_family', family.name);
  }

  void toggleSurahThemeBanner([bool? enabled]) {
    final next = enabled ?? !state.showSurahThemeBanner;
    state = state.copyWith(showSurahThemeBanner: next);
    _prefs?.setBool('show_surah_theme_banner', next);
  }

  void toggleTajweedColors([bool? enabled]) {
    final next = enabled ?? !state.showTajweedColors;
    state = state.copyWith(showTajweedColors: next);
    _prefs?.setBool('show_tajweed', next);
  }

  void setSelectedReciter(String reciterId) {
    state = state.copyWith(selectedReciterId: reciterId);
    _prefs?.setString('reciter_id', reciterId);
  }

  void saveLastReadingPosition({
    required int surahId,
    required String surahName,
    required int ayahNumber,
    required int pageNumber,
  }) {
    state = state.copyWith(
      lastReadSurahId: surahId,
      lastReadSurahName: surahName,
      lastReadAyahNumber: ayahNumber,
      lastReadPage: pageNumber,
    );
    _prefs
      ?..setInt('last_surah_id', surahId)
      ..setString('last_surah_name', surahName)
      ..setInt('last_ayah_num', ayahNumber)
      ..setInt('last_page', pageNumber);
  }

  void setCityPreset(CityPreset city) {
    state = state.copyWith(
      cityNameAr: city.nameAr,
      latitude: city.latitude,
      longitude: city.longitude,
      calculationMethodKey: city.methodKey,
    );
    _prefs
      ?..setString('city_name_ar', city.nameAr)
      ..setDouble('latitude', city.latitude)
      ..setDouble('longitude', city.longitude)
      ..setString('calc_method', city.methodKey);
  }

  void setCustomCoordinates({
    required double latitude,
    required double longitude,
    required String methodKey,
    String cityNameAr = 'موقعي الحالي (GPS)',
  }) {
    state = state.copyWith(
      cityNameAr: cityNameAr,
      latitude: latitude,
      longitude: longitude,
      calculationMethodKey: methodKey,
    );
    _prefs
      ?..setString('city_name_ar', cityNameAr)
      ..setDouble('latitude', latitude)
      ..setDouble('longitude', longitude)
      ..setString('calc_method', methodKey);
  }

  void updateFloatingDhikr({
    bool? enabled,
    bool? voiceEnabled,
    bool? quietHoursEnabled,
    bool? unlockDhikrEnabled,
    bool? floatingTasbihEnabled,
    int? floatingTasbihIntervalMinutes,
    int? intervalMinutes,
    int? quietStartHour,
    int? quietEndHour,
  }) {
    state = state.copyWith(
      floatingDhikrEnabled: enabled,
      floatingDhikrVoiceEnabled: voiceEnabled,
      quietHoursEnabled: quietHoursEnabled,
      unlockDhikrEnabled: unlockDhikrEnabled,
      floatingTasbihEnabled: floatingTasbihEnabled,
      floatingTasbihIntervalMinutes: floatingTasbihIntervalMinutes,
      floatingDhikrIntervalMinutes: intervalMinutes,
      quietHoursStartHour: quietStartHour,
      quietHoursEndHour: quietEndHour,
    );
    if (enabled != null) _prefs?.setBool('floating_dhikr', enabled);
    if (voiceEnabled != null) {
      _prefs?.setBool('floating_dhikr_voice', voiceEnabled);
    }
    if (quietHoursEnabled != null) {
      _prefs?.setBool('quiet_hours_enabled', quietHoursEnabled);
    }
    if (unlockDhikrEnabled != null) {
      _prefs?.setBool('unlock_dhikr_enabled', unlockDhikrEnabled);
    }
    if (floatingTasbihEnabled != null) {
      _prefs?.setBool('floating_tasbih_enabled', floatingTasbihEnabled);
    }
    if (floatingTasbihIntervalMinutes != null) {
      _prefs?.setInt(
        'floating_tasbih_interval',
        floatingTasbihIntervalMinutes,
      );
    }
    if (intervalMinutes != null) {
      _prefs?.setInt('floating_interval', intervalMinutes);
    }
    if (quietStartHour != null) _prefs?.setInt('quiet_start', quietStartHour);
    if (quietEndHour != null) _prefs?.setInt('quiet_end', quietEndHour);
  }

  void setQadaaRemainingDays(int count) {
    final safe = count.clamp(0, 365);
    state = state.copyWith(qadaaRemainingDays: safe);
    _prefs?.setInt('qadaa_remaining', safe);
  }

  void completeOnboarding() {
    state = state.copyWith(hasCompletedOnboarding: true);
    _prefs?.setBool('has_completed_onboarding', true);
  }

  void toggleBackgroundDhikrIndex(int index) {
    final next = List<int>.from(state.enabledBackgroundDhikrIndices);
    if (next.contains(index)) {
      // Keep at least one Dhikr selected
      if (next.length <= 1) return;
      next.remove(index);
    } else {
      next.add(index);
      next.sort();
    }
    setEnabledBackgroundDhikrIndices(next);
  }

  void setEnabledBackgroundDhikrIndices(List<int> indices) {
    if (indices.isEmpty) return;
    final sorted = List<int>.from(indices.toSet())..sort();
    state = state.copyWith(enabledBackgroundDhikrIndices: sorted);
    _prefs?.setStringList(
      'enabled_bg_dhikr_indices',
      sorted.map((e) => e.toString()).toList(),
    );
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
  AppSettingsNotifier.new,
);
