import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/platform_meta.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/friendly_errors.dart';
import '../../../core/utils/share_targets.dart';
import '../../../core/widgets/animated_pressable.dart';
import '../../../core/widgets/showcase_components.dart';
import '../../../core/widgets/app_shell.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_retry_view.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../brand_voice/presentation/brand_voice_providers.dart';
import '../../calendar/presentation/schedule_sheet.dart';
import '../../history/data/history_providers.dart';
import '../domain/entities/generation.dart';
import '../domain/entities/post_image.dart';
import '../domain/repositories/content_generator.dart';
import 'generate_providers.dart';
import 'widgets/post_editor_sheet.dart';
import 'widgets/result_card.dart';

/// Card-per-platform results with edit, regenerate, copy, share, deep
/// links and scheduling. Works for fresh generations ([initial] provided
/// via route extra) and history entries (loaded by id).
class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({
    super.key,
    required this.generationId,
    this.initial,
  });

  final String generationId;
  final GenerationResult? initial;

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  GenerationResult? _result;
  bool _loading = false;
  String? _error;
  final Set<PostPlatform> _regenerating = {};

  /// Session-scoped images keyed per platform/plan-day post.
  final Map<String, GeneratedImage> _images = {};
  final Set<String> _imageBusy = {};

  @override
  void initState() {
    super.initState();
    _result = widget.initial;
    if (_result == null) _load();
  }

  Future<void> _load() async {
    final session = ref.read(currentSessionProvider);
    if (session == null) {
      setState(() => _error = 'Sign in to view this result.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loaded = await ref
          .read(historyRepositoryProvider)
          .getById(session.uid, widget.generationId);
      if (!mounted) return;
      setState(() {
        _result = loaded;
        _loading = false;
        if (loaded == null) _error = 'This generation no longer exists.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = friendlyMessage(e);
      });
    }
  }

  // ------------------------------------------------------------- mutations

  Future<void> _persist(GenerationResult updated) async {
    final session = ref.read(currentSessionProvider);
    if (session == null) return;
    try {
      await ref.read(historyRepositoryProvider).update(session.uid, updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved locally, but sync failed.')),
        );
      }
    }
  }

  Future<void> _editPost(GeneratedPost post) async {
    final updated =
        await showPostEditor(context, post, onImprove: _improveDraft);
    if (updated == null) return;
    final current = _result;
    if (current == null) return;
    final next = current.copyWith(
      posts: [
        for (final p in current.posts)
          p.platform == post.platform &&
                  p.planDay == post.planDay &&
                  p.primaryText == post.primaryText
              ? updated
              : p
      ],
    );
    setState(() => _result = next);
    await _persist(next);
  }

  Future<GeneratedPost> _improveDraft(
      GeneratedPost draft, String instruction) async {
    final current = _result!;
    final session = ref.read(currentSessionProvider)!;
    final request = current.request;
    final summary =
        await ref.read(activeBrandVoiceProvider).summaryFor(session.uid);
    final updated = await ref.read(regeneratePostUseCaseProvider).execute(
          job: GenerationJob(
              request: GenerateRequest(
                  idea:
                      '${request.idea}\n\nEdit instruction: $instruction. Revise the previous draft while preserving its facts.',
                  platforms: [draft.platform],
                  tone: request.tone,
                  language: request.language,
                  kind: request.kind,
                  sourceTitle: request.sourceTitle),
              brandVoiceSummary: summary),
          platform: draft.platform,
          previous: draft,
        );
    return updated.copyWith(planDay: draft.planDay, planTheme: draft.planTheme);
  }

  Future<void> _regeneratePost(GeneratedPost post) async {
    final current = _result;
    final session = ref.read(currentSessionProvider);
    if (current == null || session == null) return;

    setState(() => _regenerating.add(post.platform));
    try {
      final summary =
          await ref.read(activeBrandVoiceProvider).summaryFor(session.uid);
      final updated = await ref.read(regeneratePostUseCaseProvider).execute(
            job: GenerationJob(
              request: current.request,
              brandVoiceSummary: summary,
            ),
            platform: post.platform,
            previous: post,
          );
      final next = current.copyWith(
        posts: [
          for (final p in current.posts)
            p.platform == post.platform && p.planDay == post.planDay
                ? updated
                : p
        ],
      );
      setState(() => _result = next);
      await _persist(next);
      ref.invalidate(usageInfoProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(friendlyMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _regenerating.remove(post.platform));
    }
  }

  void _copy(String text) {
    ClipboardCopy.copy(text);
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard')),
    );
  }

  // ------------------------------------------------------------ image gen

  String _imageKey(GeneratedPost post) =>
      GeneratedImage.cacheKey(post.platform.key, planDay: post.planDay);

  Future<void> _generateImage(GeneratedPost post) async {
    final current = _result;
    final session = ref.read(currentSessionProvider);
    if (current == null || session == null) return;
    final key = _imageKey(post);
    if (_imageBusy.contains(key)) return;

    setState(() => _imageBusy.add(key));
    try {
      final image = await ref.read(generatePostImageUseCaseProvider).execute(
            post: post,
            request: current.request,
            session: session,
          );
      setState(() => _images[key] = image);
      HapticFeedback.selectionClick();
      ref.invalidate(usageInfoProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(friendlyMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _imageBusy.remove(key));
    }
  }

  void _shareImage(GeneratedPost post) {
    final image = _images[_imageKey(post)];
    if (image == null) return;
    ShareTargets.shareImage(context, image,
        name: 'postpilot-${post.platform.key}');
  }

  Future<void> _schedule(GeneratedPost post) async {
    final scheduled = await showScheduleSheet(
      context,
      platform: post.platform,
      title: post.planTheme ?? post.primaryText,
      body: post.primaryText,
      generationId: widget.generationId,
    );
    if (scheduled && mounted) {
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Added to your ${post.platform.label} calendar')),
      );
    }
  }

  Future<void> _delete() async {
    final session = ref.read(currentSessionProvider);
    if (session == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this generation?'),
        content: const Text(
          'The posts and their history entry will be removed.',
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
    if (confirmed != true) return;
    await ref
        .read(historyRepositoryProvider)
        .delete(session.uid, widget.generationId);
    if (mounted) context.pop();
  }

  Future<void> _toggleFavorite() async {
    final current = _result;
    if (current == null) return;
    final next = current.copyWith(favorite: !current.favorite);
    setState(() => _result = next);
    await _persist(next);
  }

  // ----------------------------------------------------------------- build

  Future<void> _chooseImagePost(List<GeneratedPost> posts) async {
    final post = await showModalBottomSheet<GeneratedPost>(
        context: context,
        builder: (sheet) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final p in posts)
                ListTile(
                    leading: PlatformMark(p.platform),
                    title: Text(p.platform.label),
                    subtitle: Text(p.primaryText,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.pop(sheet, p))
            ])));
    if (post != null && mounted) await _generateImage(post);
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Result')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null || result == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Result')),
        body: ErrorRetryView(
          message: _error ?? 'Nothing to show.',
          onRetry: _load,
        ),
      );
    }

    final posts = result.posts;
    final isPlan = result.request.kind == GenerationKind.plan;

    return Scaffold(
      appBar: AppBar(
        title: const SizedBox.shrink(),
        actions: [
          IconButton(
            tooltip: result.favorite ? 'Remove favorite' : 'Favorite',
            onPressed: _toggleFavorite,
            icon: Icon(
              result.favorite ? Icons.star_rounded : Icons.star_border_rounded,
              color: result.favorite
                  ? Theme.of(context).colorScheme.tertiary
                  : null,
            ),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
          ),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: const AppNavigationBar(selectedIndex: 0),
      body: posts.isEmpty
          ? EmptyState(
              icon: Icons.inbox_rounded,
              title: 'No posts here',
              subtitle: 'This generation came back empty. Start a new draft.',
              action: FilledButton.tonalIcon(
                onPressed: () => GoRouter.of(context).go(Routes.generate),
                icon: const Icon(Icons.auto_awesome),
                label: const Text('New draft'),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              itemCount: posts.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return ScreenHeading(
                      isPlan
                          ? 'Your 7-day plan is ready!'
                          : 'Your posts are ready!',
                      'Created for your selected platforms.');
                }
                if (index == posts.length + 1) {
                  return Card(
                      child: ListTile(
                          leading: Icon(Icons.auto_awesome_outlined,
                              color: Theme.of(context).colorScheme.primary),
                          title: const Text('Create matching visuals',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700)),
                          subtitle: const Text(
                              'Generate an AI image for any post',
                              style: TextStyle(fontSize: 11)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _chooseImagePost(posts)));
                }
                final post = posts[index - 1];
                return Entrance(
                  delay: Duration(milliseconds: 90 * index.clamp(0, 6)),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ResultCard(
                      post: post,
                      regenerating: _regenerating.contains(post.platform),
                      image: _images[_imageKey(post)],
                      imageBusy: _imageBusy.contains(_imageKey(post)),
                      onGenerateImage: () => _generateImage(post),
                      onShareImage: () => _shareImage(post),
                      onEdit: () => _editPost(post),
                      onRegenerate: () => _regeneratePost(post),
                      onCopy: () => _copy(post.primaryText),
                      onShare: () => ShareTargets.shareText(
                        context,
                        post.primaryText,
                      ),
                      onOpen: () => ShareTargets.openComposer(
                        context,
                        post.platform,
                        post.primaryText,
                      ),
                      onSchedule: () => _schedule(post),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
