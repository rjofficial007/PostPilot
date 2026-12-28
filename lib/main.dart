import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/di/firebase_providers.dart';
import 'features/calendar/data/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Settings are synchronous (SharedPreferences) so theme/defaults are
  // available on first frame.
  final prefs = await SharedPreferences.getInstance();

  // Local notifications power the content-calendar reminders.
  await NotificationService.instance.init();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const PostPilotApp(),
    ),
  );
}
