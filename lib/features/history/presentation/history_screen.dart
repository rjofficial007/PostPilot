import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/animated_pressable.dart';
import '../../../core/widgets/showcase_components.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_retry_view.dart';
import '../../../core/widgets/pulsing_placeholder.dart';
import '../../generate/domain/entities/generation.dart';
import '../domain/repositories/history_repository.dart';
import 'history_providers.dart';

/// Saved generations: search, favorites, folders.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = ref.watch(historyControllerProvider);
    final controller = ref.read(historyControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your content'),
        actions: [
          IconButton(
            tooltip: 'New folder',
            onPressed: () => _createFolder(context),
            icon: const Icon(Icons.create_new_folder_outlined),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 15),
              child: Text('Everything you’ve created, in one place.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: controller.setQuery,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search your content…',
                suffixIcon: state.query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          controller.setQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          // Filter chips: All / Favorites / folders
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: state.filterMode == HistoryFilterMode.all,
                    onSelected: (_) => controller.setFilterMode(
                      HistoryFilterMode.all,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: scheme.tertiary,
                    ),
                    label: const Text('Favorites'),
                    selected: state.filterMode == HistoryFilterMode.favorites,
                    onSelected: (_) => controller.setFilterMode(
                      HistoryFilterMode.favorites,
                    ),
                  ),
                ),
                for (final folder in state.folders)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      avatar: const Icon(Icons.folder_outlined, size: 16),
                      label: Text(folder.name),
                      selected: state.filterMode == HistoryFilterMode.folder &&
                          state.selectedFolderId == folder.id,
                      onSelected: (_) => controller.setFolder(folder.id),
                      onDeleted: () => _confirmDeleteFolder(context, folder),
                    ),
                  ),
              ],
            ),
          ),
          const Padding(
              padding: EdgeInsets.fromLTRB(20, 15, 20, 4),
              child: Text('Recent generations',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
          Expanded(
            child: state.error != null
                ? ErrorRetryView(
                    message: state.error!,
                    onRetry: controller.watch,
                  )
                : state.loading
                    ? ListView(
                        padding: const EdgeInsets.all(16),
                        children: const [
                          PulsingPlaceholder(height: 120),
                          SizedBox(height: 12),
                          PulsingPlaceholder(height: 120),
                        ],
                      )
                    : state.visible.isEmpty
                        ? EmptyState(
                            icon: Icons.history_toggle_off,
                            title: state.query.isEmpty
                                ? 'No saved generations yet'
                                : 'No matches for "${state.query}"',
                            subtitle: state.query.isEmpty
                                ? 'Every generation is saved here '
                                    'automatically.'
                                : 'Try a different search term.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                            itemCount: state.visible.length,
                            itemBuilder: (context, index) {
                              final result = state.visible[index];
                              return Entrance(
                                delay: Duration(
                                  milliseconds: 50 * index.clamp(0, 8),
                                ),
                                child: _GenerationTile(result: result),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  Future<void> _createFolder(BuildContext context) async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New folder'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Folder name',
            hintText: 'e.g. Launch week',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(nameController.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      await ref
          .read(historyControllerProvider.notifier)
          .createFolder(name.trim());
    }
    nameController.dispose();
  }

  Future<void> _confirmDeleteFolder(
    BuildContext context,
    HistoryFolder folder,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete "${folder.name}"?'),
        content: const Text(
          'Posts stay in History — they just leave the folder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete folder'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(historyControllerProvider.notifier).deleteFolder(folder);
    }
  }
}

class _GenerationTile extends ConsumerWidget {
  const _GenerationTile({required this.result});

  final GenerationResult result;

  /// Confirms before deleting a saved generation — irreversible.
  Future<void> _confirmDeleteGeneration(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this generation?'),
        content: const Text(
          'Its saved posts and history entry will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(historyControllerProvider.notifier).delete(result);
    }
  }

  void _showActions(BuildContext context, WidgetRef ref) {
    final folders = ref.read(historyControllerProvider).folders;
    final controller = ref.read(historyControllerProvider.notifier);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.folder_open),
              title: const Text('Move to folder'),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                final folderId = await showModalBottomSheet<String>(
                  context: context,
                  builder: (_) => SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.folder_off_outlined),
                          title: const Text('No folder'),
                          onTap: () => Navigator.pop(context, '__none__'),
                        ),
                        for (final folder in folders)
                          ListTile(
                            leading: const Icon(Icons.folder_outlined),
                            title: Text(folder.name),
                            onTap: () => Navigator.pop(context, folder.id),
                          ),
                      ],
                    ),
                  ),
                );
                if (folderId != null) {
                  await controller.moveToFolder(
                    result,
                    folderId == '__none__' ? null : folderId,
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _confirmDeleteGeneration(context, ref);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final controller = ref.read(historyControllerProvider.notifier);

    return AnimatedPressable(
      onTap: () => context.push(Routes.result(result.id), extra: result),
      onLongPress: () => _showActions(context, ref),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      result.request.idea,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: result.favorite ? 'Remove favorite' : 'Favorite',
                    onPressed: () => controller.toggleFavorite(result),
                    icon: Icon(
                      result.favorite
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 22,
                      color: result.favorite
                          ? scheme.tertiary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                  IconButton(
                      tooltip: 'Content actions',
                      onPressed: () => _showActions(context, ref),
                      icon: const Icon(Icons.more_horiz, size: 20)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final post in result.posts.take(5))
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: PlatformMark(post.platform, size: 21),
                    ),
                  if (result.request.kind == GenerationKind.plan)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        '7-day plan',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const Spacer(),
                  Text(
                    Formatters.smartDate(result.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
