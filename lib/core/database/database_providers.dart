import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'content_database.dart';
import 'user_database.dart';

/// Overridden in `main.dart` (or in tests) once pre-populated ContentDatabase is ready.
final contentDatabaseProvider = Provider<ContentDatabase>((ref) {
  throw UnimplementedError('contentDatabaseProvider must be overridden at startup');
});

/// Overridden in `main.dart` (or in tests) once UserDatabase is ready.
final userDatabaseProvider = Provider<UserDatabase>((ref) {
  throw UnimplementedError('userDatabaseProvider must be overridden at startup');
});

/// Revision bump notifier so reactive UI screens refresh smoothly after user DB writes.
class UserDataRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final userDataRevisionProvider =
    NotifierProvider<UserDataRevisionNotifier, int>(
  UserDataRevisionNotifier.new,
);
