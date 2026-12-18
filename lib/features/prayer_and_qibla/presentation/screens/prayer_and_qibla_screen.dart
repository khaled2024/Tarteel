import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/services/time_context_service.dart';
import '../../../../core/utils/arabic_normalizer.dart';
import '../../../../core/widgets/calm_card.dart';

/// Offline Prayer Times + Last Third of Night + Offline Qibla Compass.
class PrayerAndQiblaScreen extends ConsumerWidget {
  const PrayerAndQiblaScreen({super.key});

  String _fmt(DateTime dt) =>
      ArabicNormalizer.toArabicDigits(DateFormat('hh:mm a').format(dt));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final settings = ref.watch(appSettingsProvider);
    final ctx = ref.watch(spiritualContextProvider);
    final p = ctx.prayers;

    final rows = [
      ('الفجر', p.fajr, Icons.wb_twilight_rounded),
      ('الشروق', p.sunrise, Icons.wb_sunny_outlined),
      ('الظهر', p.dhuhr, Icons.wb_sunny_rounded),
      ('العصر', p.asr, Icons.light_mode_outlined),
      ('المغرب', p.maghrib, Icons.nights_stay_outlined),
      ('العشاء', p.isha, Icons.nights_stay_rounded),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('مواقيت الصلاة والقبلة'),
        actions: [
          TextButton.icon(
            onPressed: () => _showCityPicker(context, ref, settings),
            icon: const Icon(Icons.location_on_outlined, size: 18),
            label: Text(settings.cityNameAr),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.s24),
          children: [
            // Highlight Next Prayer & Last Third of Night
            CalmCard(
              padding: const EdgeInsets.all(AppSpacing.s24),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFF17453A), Color(0xFF0D2520)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الصلاة القادمة: ${p.nextPrayerNameAr}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF6F1E7),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الموعد: ${_fmt(p.nextPrayerTime)} • ${ctx.hijriFormattedAr}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFFC2D6CE),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8B37B).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFFE5C48F),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'يبدأ الثلث الأخير لقيام الليل: ${_fmt(p.lastThirdOfNightStart)}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFE5C48F),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s24),

            // Prayer times list
            Text(
              'مواقيت اليوم (تعمل ١٠٠٪ بدون إنترنت)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),

            CalmCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s8,
              ),
              child: Column(
                children: List.generate(rows.length, (i) {
                  final r = rows[i];
                  final isNext = r.$1 == p.nextPrayerNameAr;
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        leading: Icon(
                          r.$3,
                          color: isNext ? c.gold : c.accent,
                        ),
                        title: Text(
                          r.$1,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: isNext ? c.gold : c.textPrimary,
                                  ),
                        ),
                        trailing: Text(
                          _fmt(r.$2),
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: isNext ? c.gold : c.textPrimary,
                                  ),
                        ),
                      ),
                      if (i < rows.length - 1)
                        Divider(color: c.borderSubtle, height: 1),
                    ],
                  );
                }),
              ),
            ),
            const SizedBox(height: AppSpacing.s24),

            // Offline Qibla Compass
            Text(
              'بوصلة القبلة المشرفة',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s12),
            _QiblaCompassCard(
              qiblaDegrees: p.qiblaDegreesFromNorth,
              cityName: settings.cityNameAr,
            ),
          ],
        ),
      ),
    );
  }

  void _showCityPicker(
    BuildContext context,
    WidgetRef ref,
    AppSettingsState settings,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s24,
              AppSpacing.s8,
              AppSpacing.s24,
              AppSpacing.s24,
            ),
            children: [
              Text(
                'اختر مدينتك لحساب المواقيت والقبلة محلياً',
                style: Theme.of(ctx).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.s12),
              FilledButton.icon(
                onPressed: () async {
                  final res = await LocationService.detectCurrentLocation();
                  if (!ctx.mounted) return;
                  if (res.success &&
                      res.latitude != null &&
                      res.longitude != null) {
                    ref.read(appSettingsProvider.notifier).setCustomCoordinates(
                          latitude: res.latitude!,
                          longitude: res.longitude!,
                          methodKey: res.methodKey ?? 'muslim_world_league',
                          cityNameAr: res.cityNameAr ?? 'موقعي الحالي (GPS)',
                        );
                    Navigator.pop(ctx);
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(res.messageAr)),
                  );
                },
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: const Text('تحديد موقعي تلقائياً (GPS)'),
              ),
              const SizedBox(height: AppSpacing.s12),
              ...kPresetCities.map((city) {
                final selected = city.nameAr == settings.cityNameAr;
                return ListTile(
                  title: Text('${city.nameAr} • ${city.countryAr}'),
                  trailing: selected
                      ? Icon(Icons.check_circle_rounded, color: ctx.colors.accent)
                      : null,
                  onTap: () {
                    ref.read(appSettingsProvider.notifier).setCityPreset(city);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _QiblaCompassCard extends StatelessWidget {
  final double qiblaDegrees;
  final String cityName;

  const _QiblaCompassCard({
    required this.qiblaDegrees,
    required this.cityName,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final supportsSensor = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);

    final stream = supportsSensor ? FlutterCompass.events : null;

    return CalmCard(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: StreamBuilder<CompassEvent>(
        stream: stream,
        builder: (context, snapshot) {
          final heading = snapshot.data?.heading;
          final relativeAngleDeg =
              heading != null ? (qiblaDegrees - heading) : qiblaDegrees;
          final angleRad = relativeAngleDeg * (math.pi / 180.0);

          return Column(
            children: [
              SizedBox(
                width: 170,
                height: 170,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 170,
                      height: 170,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.surfaceElevated,
                        border: Border.all(
                          color: c.gold.withValues(alpha: 0.4),
                          width: 2,
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: angleRad,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.navigation_rounded,
                            size: 48,
                            color: c.gold,
                          ),
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: c.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              Text(
                'زاوية القبلة من الشمال في $cityName: ${ArabicNormalizer.toArabicDigits(qiblaDegrees.round())}°',
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                heading != null
                    ? 'وجّه الهاتف حتى يشير السهم الذهبي للأعلى نحو الكعبة المشرفة'
                    : 'حسّاس البوصلة يعمل تلقائياً على الهاتف المحمول لتوجيه السهم مباشرة نحو القبلة',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }
}
