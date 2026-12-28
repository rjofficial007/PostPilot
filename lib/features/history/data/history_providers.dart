import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firestore_history_repository.dart';
import '../domain/repositories/history_repository.dart';

final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  return FirestoreHistoryRepository();
});
