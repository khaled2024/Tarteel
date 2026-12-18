import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/database/content_database.dart';
import 'core/database/database_providers.dart';
import 'core/database/user_database.dart';
import 'core/services/android_overlay_service.dart' as overlay_service;
import 'core/services/settings_service.dart';

/// Entry point for the Android floating overlay engine. It MUST be declared
/// directly in the root library (`main.dart`) so that AOT release builds can
/// resolve it by name (re-exports are not resolvable in release mode).
@pragma('vm:entry-point')
void overlayMain() => overlay_service.overlayMain();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.tarteel.app.tarteel.channel.audio',
      androidNotificationChannelName: 'تلاوة وإذاعة ترتيل',
      androidNotificationOngoing: true,
      androidNotificationIcon: 'mipmap/launcher_icon',
    );
  } catch (_) {}

  final results = await Future.wait<Object>([
    SharedPreferences.getInstance(),
    ContentDatabase.initialize(),
    UserDatabase.initialize(),
  ]);

  final prefs = results[0] as SharedPreferences;
  final contentDb = results[1] as ContentDatabase;
  final userDb = results[2] as UserDatabase;

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        contentDatabaseProvider.overrideWithValue(contentDb),
        userDatabaseProvider.overrideWithValue(userDb),
      ],
      child: const TarteelApp(),
    ),
  );
}
