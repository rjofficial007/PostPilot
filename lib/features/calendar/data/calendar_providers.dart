import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firestore_calendar_repository.dart';
import '../domain/repositories/calendar_repository.dart';

final calendarRepositoryProvider = Provider<CalendarRepository>((ref) {
  return FirestoreCalendarRepository();
});
