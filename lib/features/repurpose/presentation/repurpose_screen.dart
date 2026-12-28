import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/showcase_components.dart';
import '../../../core/utils/share_targets.dart';
import '../../generate/domain/entities/generation.dart';
import '../../generate/domain/entities/plan.dart';
import '../../generate/presentation/widgets/creation_status.dart';
import '../../generate/presentation/generate_providers.dart';
import '../../generate/presentation/widgets/result_card.dart';
import '../../calendar/presentation/schedule_sheet.dart';
import 'repurpose_controller.dart';

enum _SourceKind { blog, youtube, text }

class RepurposeScreen extends ConsumerStatefulWidget {
  const RepurposeScreen({super.key});
  @override
  ConsumerState<RepurposeScreen> createState() => _RepurposeScreenState();
}

class _RepurposeScreenState extends ConsumerState<RepurposeScreen> {
  final _input = TextEditingController();
  _SourceKind _kind = _SourceKind.blog;
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(repurposeControllerProvider);
    final c = ref.read(repurposeControllerProvider.notifier);
    final s = Theme.of(context).colorScheme;
    ref.listen<RepurposeState>(repurposeControllerProvider, (prev, next) {
      if (_input.text != next.input) {
        _input.value = TextEditingValue(
            text: next.input,
            selection: TextSelection.collapsed(offset: next.input.length));
      }
      if (prev?.working == true &&
          !next.working &&
          next.source == RepurposeSource.blogText &&
          prev?.source == RepurposeSource.youtube &&
          next.errorMessage == null) {
        setState(() => _kind = _SourceKind.text);
      }
      if (next.result != null && prev?.result?.id != next.result!.id) {
        ref.invalidate(usageInfoProvider);
        context.push(Routes.result(next.result!.id), extra: next.result);
      }
    });
    return Scaffold(
        appBar: AppBar(
            title: const PostPilotTitle(), actions: const [UsageBadge()]),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              const ScreenHeading('Repurpose content',
                  'Give your existing content a new life.'),
              Container(
                  decoration: BoxDecoration(
                      color: s.surfaceContainerLow,
                      border: Border.all(color: s.outlineVariant),
                      borderRadius: BorderRadius.circular(10)),
                  child: Column(children: [
                    TextField(
                        controller: _input,
                        minLines: 3,
                        maxLines: 7,
                        onChanged: c.setInput,
                        decoration: const InputDecoration(
                            hintText:
                                'Paste a blog URL, YouTube link or existing content…',
                            prefixIcon: Icon(Icons.link, size: 21),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            fillColor: Colors.transparent)),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          TextButton.icon(
                              onPressed: state.working
                                  ? null
                                  : () async {
                                      final data = await Clipboard.getData(
                                          Clipboard.kTextPlain);
                                      if (mounted && data?.text != null) {
                                        c.setInput(data!.text!);
                                      }
                                    },
                              icon: const Icon(Icons.content_paste_outlined,
                                  size: 18),
                              label: const Text('Paste')),
                          SizedBox(
                              height: 18,
                              child: VerticalDivider(color: s.outlineVariant)),
                          TextButton.icon(
                              onPressed: state.working || state.input.isEmpty
                                  ? null
                                  : c.extractSource,
                              icon: const Icon(Icons.link, size: 18),
                              label: const Text('Extract'))
                        ]),
                  ])),
              const SectionLabel('Source type'),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final kind in _SourceKind.values)
                  ChoiceChip(
                      avatar: Icon(
                          kind == _SourceKind.youtube
                              ? Icons.smart_display_outlined
                              : kind == _SourceKind.blog
                                  ? Icons.description_outlined
                                  : Icons.notes_outlined,
                          size: 17,
                          color: _kind == kind ? s.onPrimary : s.primary),
                      label: Text(switch (kind) {
                        _SourceKind.blog => 'Blog article',
                        _SourceKind.youtube => 'YouTube video',
                        _SourceKind.text => 'Existing text'
                      }),
                      labelStyle: TextStyle(
                          fontSize: 11,
                          color: _kind == kind ? s.onPrimary : s.onSurface),
                      selected: _kind == kind,
                      onSelected: (_) {
                        setState(() => _kind = kind);
                        c.setSource(kind == _SourceKind.youtube
                            ? RepurposeSource.youtube
                            : RepurposeSource.blogText);
                      })
              ]),
              CreationChoices(
                  platforms: state.platforms,
                  tone: state.tone,
                  language: state.language,
                  onPlatform: c.togglePlatform,
                  onTone: c.setTone,
                  onLanguage: c.setLanguage),
              const SizedBox(height: 17),
              Card(
                  child: SwitchListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      secondary:
                          Icon(Icons.calendar_month_outlined, color: s.primary),
                      title: const Text('Create a 7-day content plan',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      subtitle: const Text(
                          'Turn one source into a week of content.',
                          style: TextStyle(fontSize: 11)),
                      value: state.createWeek,
                      onChanged: state.working ? null : c.setCreateWeek)),
              const SizedBox(height: 15),
              PrimaryAction(
                  label:
                      state.working ? state.statusLabel : 'Repurpose content',
                  icon: Icons.autorenew_rounded,
                  busy: state.working,
                  onPressed: state.canStart
                      ? () {
                          HapticFeedback.lightImpact();
                          c.createPlan();
                        }
                      : null),
              if (state.errorMessage != null)
                InlineError(state.errorMessage!, onRetry: c.createPlan),
              if (state.plan != null) ...[
                const SizedBox(height: 24),
                for (final day in state.plan!.days) _DaySection(day: day)
              ],
            ]));
  }
}

class _DaySection extends ConsumerWidget {
  const _DaySection({required this.day});

  final PlanDay day;

  void _copy(BuildContext context, GeneratedPost post) {
    ClipboardCopy.copy(post.primaryText);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard ✓')),
    );
  }

  Future<void> _schedule(
    BuildContext context,
    WidgetRef ref,
    GeneratedPost post,
  ) async {
    await showScheduleSheet(
      context,
      platform: post.platform,
      title: post.planTheme ?? post.primaryText,
      body: post.primaryText,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Text(
                'Day ${day.day}',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  day.theme,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final post in day.posts)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: ResultCard(
              post: post,
              onCopy: () => _copy(context, post),
              onShare: () => ShareTargets.shareText(context, post.primaryText),
              onOpen: () => ShareTargets.openComposer(
                context,
                post.platform,
                post.primaryText,
              ),
              onSchedule: () => _schedule(context, ref, post),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}
