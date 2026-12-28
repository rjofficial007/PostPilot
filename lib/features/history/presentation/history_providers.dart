import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/debouncer.dart';
import '../../../core/utils/friendly_errors.dart';
import '../../auth/domain/entities/session.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../generate/domain/entities/generation.dart';
import '../data/history_providers.dart';
import '../domain/repositories/history_repository.dart';

class HistoryState {
  const HistoryState({
    required this.items,
    required this.folders,
    required this.filterMode,
    required this.query,
    required this.loading,
    this.error,
    this.selectedFolderId,
  });

  final List<GenerationResult> items;
  final List<HistoryFolder> folders;
  final HistoryFilterMode filterMode;
  final String query;
  final bool loading;
  final String? error;
  final String? selectedFolderId;

  List<GenerationResult> get visible {
    Iterable<GenerationResult> result = items;
    if (filterMode == HistoryFilterMode.favorites) {
      result = result.where((r) => r.favorite);
    }
    if (filterMode == HistoryFilterMode.folder && selectedFolderId != null) {
      result = result.where((r) => r.folderId == selectedFolderId);
    }
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((r) => r.searchableText.contains(q));
    }
    return result.toList();
  }

  HistoryState copyWith({
    List<GenerationResult>? items,
    List<HistoryFolder>? folders,
    HistoryFilterMode? filterMode,
    String? query,
    bool? loading,
    String? error,
    String? selectedFolderId,
    bool clearError = false,
  }) =>
      HistoryState(
        items: items ?? this.items,
        folders: folders ?? this.folders,
        filterMode: filterMode ?? this.filterMode,
        query: query ?? this.query,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
        selectedFolderId: selectedFolderId ?? this.selectedFolderId,
      );
}

/// Search (debounced, client-side over the watched list), favorites and
/// folders.
class HistoryController extends StateNotifier<HistoryState> {
  HistoryController(
    this._repository, {
    required Session? Function() sessionLookup,
  })  : _sessionLookup = sessionLookup,
        super(
          const HistoryState(
            items: [],
            folders: [],
            filterMode: HistoryFilterMode.all,
            query: '',
            loading: false,
          ),
        );

  final HistoryRepository _repository;
  final Session? Function() _sessionLookup;
  final Debouncer _debouncer = Debouncer();
  StreamSubscription<List<GenerationResult>>? _itemsSub;
  StreamSubscription<List<HistoryFolder>>? _foldersSub;

  void watch() {
    final session = _sessionLookup();
    if (session == null) return;
    _itemsSub?.cancel();
    _foldersSub?.cancel();
    state = state.copyWith(loading: true, clearError: true);
    _itemsSub = _repository.watchAll(session.uid).listen(
          (items) => state = state.copyWith(items: items, loading: false),
          onError: (Object e) => state = state.copyWith(
            loading: false,
            error: friendlyMessage(e),
          ),
        );
    _foldersSub = _repository.watchFolders(session.uid).listen(
          (folders) => state = state.copyWith(folders: folders),
          onError: (Object e) =>
              state = state.copyWith(error: friendlyMessage(e)),
        );
  }

  void setQuery(String value) {
    _debouncer(() {
      if (mounted) state = state.copyWith(query: value);
    });
  }

  void setFilterMode(HistoryFilterMode mode) =>
      state = state.copyWith(filterMode: mode, selectedFolderId: null);

  void setFolder(String folderId) => state = state.copyWith(
        filterMode: HistoryFilterMode.folder,
        selectedFolderId: folderId,
      );

  Future<void> toggleFavorite(GenerationResult result) async {
    final session = _sessionLookup();
    if (session == null) return;
    await _repository.update(
      session.uid,
      result.copyWith(favorite: !result.favorite),
    );
  }

  Future<void> moveToFolder(GenerationResult result, String? folderId) async {
    final session = _sessionLookup();
    if (session == null) return;
    await _repository.update(session.uid, result.copyWith(folderId: folderId));
  }

  Future<void> delete(GenerationResult result) async {
    final session = _sessionLookup();
    if (session == null) return;
    await _repository.delete(session.uid, result.id);
  }

  Future<void> createFolder(String name) async {
    final session = _sessionLookup();
    if (session == null) return;
    await _repository.createFolder(session.uid, name);
  }

  Future<void> deleteFolder(HistoryFolder folder) async {
    final session = _sessionLookup();
    if (session == null) return;
    await _repository.deleteFolder(session.uid, folder.id);
  }

  @override
  void dispose() {
    _itemsSub?.cancel();
    _foldersSub?.cancel();
    _debouncer.dispose();
    super.dispose();
  }
}

final historyControllerProvider =
    StateNotifierProvider<HistoryController, HistoryState>((ref) {
  return HistoryController(
    ref.watch(historyRepositoryProvider),
    sessionLookup: () => ref.read(currentSessionProvider),
  )..watch();
});
