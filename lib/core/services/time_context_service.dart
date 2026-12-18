import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri/hijri_calendar.dart';

import '../utils/arabic_normalizer.dart';
import 'settings_service.dart';

enum SpiritualDayPhase {
  morning, // Fajr -> ~10:30 AM
  midday, // ~10:30 AM -> Asr
  evening, // Asr -> Isha + 1h
  night, // Late evening / Sleep / Qiyam
}

@immutable
class PrayerScheduleSnapshot {
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
  final DateTime lastThirdOfNightStart;
  final String nextPrayerNameAr;
  final DateTime nextPrayerTime;
  final Duration timeUntilNextPrayer;
  final double qiblaDegreesFromNorth;

  const PrayerScheduleSnapshot({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.lastThirdOfNightStart,
    required this.nextPrayerNameAr,
    required this.nextPrayerTime,
    required this.timeUntilNextPrayer,
    required this.qiblaDegreesFromNorth,
  });
}

@immutable
class SpiritualContextSnapshot {
  final DateTime now;
  final SpiritualDayPhase phase;
  final bool isFriday;
  final bool isBlessedResponseTime;
  final String blessedTimeReasonAr;
  final String hijriFormattedAr;
  final int hijriDay;
  final int hijriMonth;
  final int hijriYear;
  final String? seasonalBannerTitle;
  final String? seasonalBannerSubtitle;
  final String heroGreeting;
  final String heroTitle;
  final String heroSubtitle;
  final String heroActionLabel;
  final String heroTargetRoute; // e.g. '/adhkar/morning', '/adhkar/evening', '/adhkar/sleep', '/quran/read?surah=18'
  final String? secondaryActionLabel;
  final String? secondaryTargetRoute;
  final PrayerScheduleSnapshot prayers;

  const SpiritualContextSnapshot({
    required this.now,
    required this.phase,
    required this.isFriday,
    required this.isBlessedResponseTime,
    required this.blessedTimeReasonAr,
    required this.hijriFormattedAr,
    required this.hijriDay,
    required this.hijriMonth,
    required this.hijriYear,
    required this.seasonalBannerTitle,
    required this.seasonalBannerSubtitle,
    required this.heroGreeting,
    required this.heroTitle,
    required this.heroSubtitle,
    required this.heroActionLabel,
    required this.heroTargetRoute,
    this.secondaryActionLabel,
    this.secondaryTargetRoute,
    required this.prayers,
  });
}

class TimeContextEngine {
  const TimeContextEngine._();

  static const List<String> _hijriMonthsAr = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static CalculationParameters _paramsForKey(String key) {
    switch (key) {
      case 'egyptian':
        return CalculationMethod.egyptian.getParameters();
      case 'dubai':
        return CalculationMethod.dubai.getParameters();
      case 'kuwait':
        return CalculationMethod.kuwait.getParameters();
      case 'qatar':
        return CalculationMethod.qatar.getParameters();
      case 'muslim_world_league':
        return CalculationMethod.muslim_world_league.getParameters();
      case 'umm_al_qura':
      default:
        return CalculationMethod.umm_al_qura.getParameters();
    }
  }

  static PrayerScheduleSnapshot computePrayers({
    required DateTime now,
    required double latitude,
    required double longitude,
    required String methodKey,
  }) {
    final coords = Coordinates(latitude, longitude);
    final params = _paramsForKey(methodKey)..madhab = Madhab.shafi;
    final todayDate = DateComponents.from(now);
    final todayTimes = PrayerTimes(coords, todayDate, params);
    final tomorrowDate = DateComponents.from(now.add(const Duration(days: 1)));
    final tomorrowTimes = PrayerTimes(coords, tomorrowDate, params);

    // Last third of the night = Maghrib -> next Fajr divided into 3 parts
    final nightStart = todayTimes.maghrib;
    final nextFajr = tomorrowTimes.fajr;
    final nightDuration = nextFajr.difference(nightStart);
    final lastThirdStart = nextFajr.subtract(
      Duration(minutes: (nightDuration.inMinutes / 3).round()),
    );

    final ordered = <(String, DateTime)>[
      ('الفجر', todayTimes.fajr),
      ('الشروق', todayTimes.sunrise),
      ('الظهر', todayTimes.dhuhr),
      ('العصر', todayTimes.asr),
      ('المغرب', todayTimes.maghrib),
      ('العشاء', todayTimes.isha),
    ];

    String nextName = 'الفجر';
    DateTime nextTime = tomorrowTimes.fajr;
    for (final entry in ordered) {
      if (entry.$2.isAfter(now)) {
        nextName = entry.$1;
        nextTime = entry.$2;
        break;
      }
    }

    final qibla = Qibla(coords).direction;

    return PrayerScheduleSnapshot(
      fajr: todayTimes.fajr,
      sunrise: todayTimes.sunrise,
      dhuhr: todayTimes.dhuhr,
      asr: todayTimes.asr,
      maghrib: todayTimes.maghrib,
      isha: todayTimes.isha,
      lastThirdOfNightStart: lastThirdStart,
      nextPrayerNameAr: nextName,
      nextPrayerTime: nextTime,
      timeUntilNextPrayer: nextTime.difference(now),
      qiblaDegreesFromNorth: qibla,
    );
  }

  static SpiritualContextSnapshot evaluate({
    required DateTime now,
    required AppSettingsState settings,
  }) {
    final prayers = computePrayers(
      now: now,
      latitude: settings.latitude,
      longitude: settings.longitude,
      methodKey: settings.calculationMethodKey,
    );

    final hijri = HijriCalendar.fromDate(now);
    final monthName = _hijriMonthsAr[(hijri.hMonth - 1).clamp(0, 11)];
    final hijriFormatted =
        '${ArabicNormalizer.toArabicDigits(hijri.hDay)} $monthName ${ArabicNormalizer.toArabicDigits(hijri.hYear)} هـ';

    final isFriday = now.weekday == DateTime.friday;

    // Determine phase from actual sun/prayer times
    final SpiritualDayPhase phase;
    final morningEnd = prayers.sunrise.add(const Duration(hours: 4));
    final nightStart = prayers.isha.add(const Duration(minutes: 50));

    if (now.isAfter(prayers.fajr.subtract(const Duration(minutes: 20))) &&
        now.isBefore(morningEnd)) {
      phase = SpiritualDayPhase.morning;
    } else if (now.isAtSameMomentAs(morningEnd) ||
        (now.isAfter(morningEnd) && now.isBefore(prayers.asr))) {
      phase = SpiritualDayPhase.midday;
    } else if (now.isAtSameMomentAs(prayers.asr) ||
        (now.isAfter(prayers.asr) && now.isBefore(nightStart))) {
      phase = SpiritualDayPhase.evening;
    } else {
      phase = SpiritualDayPhase.night;
    }

    // Seasonal awareness (Hijri)
    String? seasonalTitle;
    String? seasonalSubtitle;
    if (hijri.hMonth == 9) {
      seasonalTitle = 'وضع رمضان المبارك';
      seasonalSubtitle = hijri.hDay >= 20
          ? 'العشر الأواخر المباركة — أكثر من قول: اللهم إنك عفو تحب العفو فاعف عني'
          : 'أيام القرآن والدعاء — اغتنم دعوة الصائم التي لا تُرد قبل الإفطار';
    } else if (hijri.hMonth == 12 && hijri.hDay == 9) {
      seasonalTitle = 'يوم عرفة المبارك';
      seasonalSubtitle = 'خير الدعاء دعاء يوم عرفة، وصيامه يكفّر سنتين';
    } else if (hijri.hMonth == 12 && hijri.hDay <= 10) {
      seasonalTitle = 'عشر ذي الحجة المباركة';
      seasonalSubtitle = 'ما من أيام العمل الصالح فيها أحب إلى الله من هذه الأيام';
    } else if (hijri.hDay >= 13 && hijri.hDay <= 15) {
      seasonalTitle = 'الأيام البيض (${ArabicNormalizer.toArabicDigits(hijri.hDay)} $monthName)';
      seasonalSubtitle = 'وصية النبي ﷺ بصيام ثلاثة أيام من كل شهر كصيام الدهر';
    } else if (now.weekday == DateTime.monday || now.weekday == DateTime.thursday) {
      final dayAr = now.weekday == DateTime.monday ? 'الاثنين' : 'الخميس';
      seasonalTitle = 'سُنّة يوم $dayAr';
      seasonalSubtitle = 'تُعرض الأعمال يوم الاثنين والخميس؛ يوم مبارك للصيام والذكر';
    }

    // Blessed response times detection (for surfacing "دعاء بظهر الغيب")
    bool isBlessedTime = false;
    String blessedReason = '';
    final inEarlyPreFajr = now.isBefore(prayers.fajr) &&
        now.hour < 6;
    if (inEarlyPreFajr || now.isAfter(prayers.lastThirdOfNightStart)) {
      isBlessedTime = true;
      blessedReason = 'أنت الآن في الثلث الأخير من الليل — وقت النزول الإلهي واستجابة الدعاء';
    } else if (isFriday &&
        now.isAfter(prayers.asr) &&
        now.isBefore(prayers.maghrib)) {
      isBlessedTime = true;
      blessedReason = 'آخر ساعة من يوم الجمعة قبل المغرب — ساعة استجابة لا يوافقها عبد مسلم إلا أُعطي سؤله';
    } else if (hijri.hMonth == 9 &&
        now.isAfter(prayers.maghrib.subtract(const Duration(minutes: 45))) &&
        now.isBefore(prayers.maghrib)) {
      isBlessedTime = true;
      blessedReason = 'دقائق مباركة قبيل الإفطار — للصائم دعوة لا تُرد';
    }

    // Context-aware Hero Card content
    if (isFriday &&
        phase != SpiritualDayPhase.night &&
        now.isBefore(prayers.maghrib)) {
      final beforeMaghribHour = now.isAfter(prayers.asr);
      return SpiritualContextSnapshot(
        now: now,
        phase: phase,
        isFriday: true,
        isBlessedResponseTime: isBlessedTime,
        blessedTimeReasonAr: blessedReason,
        hijriFormattedAr: hijriFormatted,
        hijriDay: hijri.hDay,
        hijriMonth: hijri.hMonth,
        hijriYear: hijri.hYear,
        seasonalBannerTitle: seasonalTitle,
        seasonalBannerSubtitle: seasonalSubtitle,
        heroGreeting: 'جمعة مباركة طيبة',
        heroTitle: beforeMaghribHour
            ? 'ساعة الاستجابة وأذكار المساء'
            : 'نور ما بين الجمعتين — سورة الكهف',
        heroSubtitle: beforeMaghribHour
            ? 'اغتنم الساعة الأخيرة قبل المغرب بالدعاء وأذكار المساء والصلاة على النبي ﷺ.'
            : 'تلاوة سورة الكهف والإكثار من الصلاة على النبي ﷺ يملآن أسبوعك نوراً وسكينة.',
        heroActionLabel: beforeMaghribHour ? 'ابدأ أذكار المساء' : 'اقرأ سورة الكهف',
        heroTargetRoute: beforeMaghribHour ? '/adhkar/read/evening' : '/quran/read?surah=18',
        secondaryActionLabel: 'الصلاة على النبي ﷺ',
        secondaryTargetRoute: '/adhkar/read/seasonal',
        prayers: prayers,
      );
    }

    switch (phase) {
      case SpiritualDayPhase.morning:
        return SpiritualContextSnapshot(
          now: now,
          phase: phase,
          isFriday: isFriday,
          isBlessedResponseTime: isBlessedTime,
          blessedTimeReasonAr: blessedReason,
          hijriFormattedAr: hijriFormatted,
          hijriDay: hijri.hDay,
          hijriMonth: hijri.hMonth,
          hijriYear: hijri.hYear,
          seasonalBannerTitle: seasonalTitle,
          seasonalBannerSubtitle: seasonalSubtitle,
          heroGreeting: 'صباح السكينة والبركة',
          heroTitle: 'حصّن يومك بأذكار الصباح',
          heroSubtitle: 'دقائق قليلة من الذكر الموثق تمنح قلبك طمأنينة وحفظاً طوال النهار.',
          heroActionLabel: 'ابدأ أذكار الصباح',
          heroTargetRoute: '/adhkar/read/morning',
          secondaryActionLabel: 'ورد الصباح القرآني',
          secondaryTargetRoute: '/quran/read?page=${settings.lastReadPage}',
          prayers: prayers,
        );
      case SpiritualDayPhase.midday:
        return SpiritualContextSnapshot(
          now: now,
          phase: phase,
          isFriday: isFriday,
          isBlessedResponseTime: isBlessedTime,
          blessedTimeReasonAr: blessedReason,
          hijriFormattedAr: hijriFormatted,
          hijriDay: hijri.hDay,
          hijriMonth: hijri.hMonth,
          hijriYear: hijri.hYear,
          seasonalBannerTitle: seasonalTitle,
          seasonalBannerSubtitle: seasonalSubtitle,
          heroGreeting: 'استراحة القلب وسط الزحام',
          heroTitle: 'جدّد طاقتك بوقفة تدبر وتسبيح',
          heroSubtitle: 'توقف لحظة عن ضجيج اليوم لتتنفس السكينة مع آية مطمئنة أو دقيقة ذكر.',
          heroActionLabel: 'جلسة معايا دقيقة (٦٠ ثانية)',
          heroTargetRoute: '/micro-worship',
          secondaryActionLabel: 'أذكار بعد الصلاة',
          secondaryTargetRoute: '/adhkar/read/after_prayer',
          prayers: prayers,
        );
      case SpiritualDayPhase.evening:
        return SpiritualContextSnapshot(
          now: now,
          phase: phase,
          isFriday: isFriday,
          isBlessedResponseTime: isBlessedTime,
          blessedTimeReasonAr: blessedReason,
          hijriFormattedAr: hijriFormatted,
          hijriDay: hijri.hDay,
          hijriMonth: hijri.hMonth,
          hijriYear: hijri.hYear,
          seasonalBannerTitle: seasonalTitle,
          seasonalBannerSubtitle: seasonalSubtitle,
          heroGreeting: 'مساء الطمأنينة والرضا',
          heroTitle: 'حان وقت أذكار المساء',
          heroSubtitle: 'اختم سعي نهارك بالشكر والحفظ الرباني قبل حلول الليل.',
          heroActionLabel: 'ابدأ أذكار المساء',
          heroTargetRoute: '/adhkar/read/evening',
          secondaryActionLabel: 'مساحة دعائي الخاصة',
          secondaryTargetRoute: '/sanctuary',
          prayers: prayers,
        );
      case SpiritualDayPhase.night:
        return SpiritualContextSnapshot(
          now: now,
          phase: phase,
          isFriday: isFriday,
          isBlessedResponseTime: isBlessedTime,
          blessedTimeReasonAr: blessedReason,
          hijriFormattedAr: hijriFormatted,
          hijriDay: hijri.hDay,
          hijriMonth: hijri.hMonth,
          hijriYear: hijri.hYear,
          seasonalBannerTitle: seasonalTitle,
          seasonalBannerSubtitle: seasonalSubtitle,
          heroGreeting: 'سكون الليل وأمان الروح',
          heroTitle: 'سورة المُلك وأذكار النوم',
          heroSubtitle: 'المنجية قبل المنام، وأذكار تختم يومك على فطرة التوحيد والسكينة.',
          heroActionLabel: 'اقرأ سورة الملك',
          heroTargetRoute: '/quran/read?surah=67',
          secondaryActionLabel: 'أذكار النوم',
          secondaryTargetRoute: '/adhkar/read/sleep',
          prayers: prayers,
        );
    }
  }
}

final spiritualContextProvider = Provider<SpiritualContextSnapshot>((ref) {
  final settings = ref.watch(appSettingsProvider);
  return TimeContextEngine.evaluate(
    now: DateTime.now(),
    settings: settings,
  );
});
