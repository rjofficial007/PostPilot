import '../../../generate/domain/entities/generation.dart';

/// A user-created grouping for generations.
class HistoryFolder {
  const HistoryFolder({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  final String id;
  final String name;
  final DateTime createdAt;
}

enum HistoryFilterMode { all, favorites, folder }

/// Persistence + query contract for saved generations. Search is done
/// client-side over the watched list (see README for the production
/// Algolia/Typesense upgrade path).
abstract class HistoryRepository {
  Stream<List<GenerationResult>> watchAll(String uid, {String? folderId});

  Future<GenerationResult?> getById(String uid, String id);

  Future<void> save(String uid, GenerationResult result);

  Future<void> update(String uid, GenerationResult result);

  Future<void> delete(String uid, String id);

  Stream<List<HistoryFolder>> watchFolders(String uid);

  Future<void> createFolder(String uid, String name);

  Future<void> deleteFolder(String uid, String folderId);
}
