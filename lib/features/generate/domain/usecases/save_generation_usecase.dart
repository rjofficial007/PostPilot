import '../entities/generation.dart';
import '../../../history/domain/repositories/history_repository.dart';

/// Persists a finished generation into the user's history.
class SaveGenerationUseCase {
  SaveGenerationUseCase(this._historyRepository);

  final HistoryRepository _historyRepository;

  Future<void> execute(String uid, GenerationResult result) =>
      _historyRepository.save(uid, result);
}
