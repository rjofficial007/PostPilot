import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/platform_meta.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/showcase_components.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/error_retry_view.dart';
import '../domain/entities/scheduled_post.dart';
import '../domain/services/best_times.dart';
import 'calendar_providers.dart';
import 'schedule_sheet.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selected;
  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(calendarControllerProvider);
    final c = ref.read(calendarControllerProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final start = _month.subtract(Duration(days: _month.weekday % 7));
    final count =
        ((_month.weekday % 7 + DateTime(_month.year, _month.month + 1, 0).day) /
                    7)
                .ceil() *
            7;
    final source =
        state.tab == CalendarTab.upcoming ? state.upcoming : state.past;
    final items = source
        .where((p) =>
            _selected == null || _sameDay(p.scheduledAt.toLocal(), _selected!))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const PostPilotTitle(), actions: [
        TextButton(
            onPressed: () => setState(() {
                  _month = DateTime(now.year, now.month);
                  _selected = DateTime(now.year, now.month, now.day);
                }),
            child: const Text('Today'))
      ]),
      body: RefreshIndicator(
          onRefresh: () async => c.watch(),
          child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              children: [
                const ScreenHeading(
                    'Content calendar', 'Stay consistent with your content.'),
                Card(
                    child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(children: [
                          Row(children: [
                            Expanded(
                                child: Text(DateFormat.yMMMM().format(_month),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium)),
                            IconButton(
                                tooltip: 'Previous month',
                                onPressed: () => setState(() {
                                      _month = DateTime(
                                          _month.year, _month.month - 1);
                                      _selected = null;
                                    }),
                                icon: const Icon(Icons.chevron_left)),
                            IconButton(
                                tooltip: 'Next month',
                                onPressed: () => setState(() {
                                      _month = DateTime(
                                          _month.year, _month.month + 1);
                                      _selected = null;
                                    }),
                                icon: const Icon(Icons.chevron_right))
                          ]),
                          Row(children: [
                            for (final day in [
                              'Sun',
                              'Mon',
                              'Tue',
                              'Wed',
                              'Thu',
                              'Fri',
                              'Sat'
                            ])
                              Expanded(
                                  child: Center(
                                      child: Text(day,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall)))
                          ]),
                          const SizedBox(height: 8),
                          GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 7),
                              itemCount: count,
                              itemBuilder: (context, index) {
                                final day = start.add(Duration(days: index));
                                final selected = _selected != null &&
                                    _sameDay(day, _selected!);
                                final today = _sameDay(now, day);
                                final events = state.items
                                    .where((p) =>
                                        _sameDay(p.scheduledAt.toLocal(), day))
                                    .toList();
                                return Semantics(
                                    label: DateFormat.yMMMMd().format(day),
                                    selected: selected,
                                    button: true,
                                    child: InkWell(
                                        borderRadius: BorderRadius.circular(10),
                                        onTap: () => setState(() {
                                              _selected = selected ? null : day;
                                              _month =
                                                  DateTime(day.year, day.month);
                                            }),
                                        child: Container(
                                            margin: const EdgeInsets.all(2),
                                            decoration: BoxDecoration(
                                                color: selected
                                                    ? scheme.primary
                                                    : today
                                                        ? scheme
                                                            .primaryContainer
                                                        : null,
                                                borderRadius:
                                                    BorderRadius.circular(10)),
                                            child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text('${day.day}',
                                                      style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight: today ||
                                                                  selected
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                          color: selected
                                                              ? scheme.onPrimary
                                                              : day.month ==
                                                                      _month
                                                                          .month
                                                                  ? scheme
                                                                      .onSurface
                                                                  : scheme
                                                                      .onSurfaceVariant
                                                                      .withValues(
                                                                          alpha:
                                                                              .45))),
                                                  const SizedBox(height: 3),
                                                  Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        for (final event
                                                            in events.take(3))
                                                          Container(
                                                              width: 3,
                                                              height: 3,
                                                              margin:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          1),
                                                              decoration: BoxDecoration(
                                                                  shape: BoxShape
                                                                      .circle,
                                                                  color: selected
                                                                      ? scheme
                                                                          .onPrimary
                                                                      : event
                                                                          .platform
                                                                          .color))
                                                      ])
                                                ]))));
                              }),
                        ]))),
                SectionLabel(
                    _selected == null
                        ? 'Upcoming posts'
                        : DateFormat.MMMEd().format(_selected!),
                    trailing: PopupMenuButton<CalendarTab>(
                        tooltip: 'Calendar filter',
                        onSelected: c.setTab,
                        itemBuilder: (_) => const [
                              PopupMenuItem(
                                  value: CalendarTab.upcoming,
                                  child: Text('Upcoming')),
                              PopupMenuItem(
                                  value: CalendarTab.all,
                                  child: Text('Past & completed'))
                            ],
                        child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                                state.tab == CalendarTab.upcoming
                                    ? 'Upcoming ▾'
                                    : 'History ▾',
                                style: TextStyle(
                                    fontSize: 12, color: scheme.primary))))),
                if (state.loading) const LinearProgressIndicator(),
                if (state.error != null)
                  ErrorRetryView(message: state.error!, onRetry: c.watch)
                else if (!state.loading && items.isEmpty)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Column(children: [
                        const Icon(Icons.event_note_outlined),
                        const SizedBox(height: 8),
                        Text(_selected == null
                            ? 'Nothing scheduled yet'
                            : 'No posts on this day'),
                        TextButton(
                            onPressed: () => context.go(Routes.generate),
                            child: const Text('Create a post'))
                      ]))
                else
                  for (var i = 0; i < items.length; i++) ...[
                    if (i == 0 ||
                        !_sameDay(items[i - 1].scheduledAt.toLocal(),
                            items[i].scheduledAt.toLocal()))
                      Padding(
                          padding: const EdgeInsets.only(bottom: 8, top: 6),
                          child: Text(
                              DateFormat.MMMMEEEEd()
                                  .format(items[i].scheduledAt.toLocal()),
                              style: Theme.of(context).textTheme.labelSmall)),
                    _EventCard(post: items[i]),
                  ],
                Card(
                    color: scheme.primaryContainer,
                    child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Icon(Icons.lightbulb_outline,
                                    size: 20, color: scheme.primary),
                                const SizedBox(width: 8),
                                const Text('Best time to post',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700))
                              ]),
                              const SizedBox(height: 7),
                              Text(
                                  BestTimes.rationale[PostPlatform.instagram] ??
                                      '',
                                  style: Theme.of(context).textTheme.bodySmall)
                            ]))),
                const SizedBox(height: 10),
                Text(
                    'Local reminders only. You publish in each platform’s app.',
                    style: Theme.of(context).textTheme.bodySmall),
              ])),
      floatingActionButton: FloatingActionButton(
          onPressed: () async {
            final p = await _pickPlatform(context);
            if (p != null && context.mounted) {
              await showScheduleSheet(context,
                  platform: p, title: '', body: '');
            }
          },
          tooltip: 'Schedule post',
          child: const Icon(Icons.add)),
    );
  }

  Future<PostPlatform?> _pickPlatform(BuildContext context) async {
    return showModalBottomSheet<PostPlatform>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final platform in PostPlatform.values)
              ListTile(
                leading: Icon(platform.icon, color: platform.color),
                title: Text(platform.label),
                subtitle: Text(
                  BestTimes.rationale[platform] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
                onTap: () => Navigator.of(sheetContext).pop(platform),
              ),
          ],
        ),
      ),
    );
  }
}

class _EventCard extends ConsumerWidget {
  const _EventCard({required this.post});

  final ScheduledPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColor = switch (post.status) {
      ScheduledStatus.pending => scheme.primary,
      ScheduledStatus.published => scheme.tertiary,
      ScheduledStatus.cancelled => scheme.outlineVariant,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PlatformMark(post.platform, size: 26),
                const SizedBox(width: 8),
                Text(
                  post.platform.label,
                  style: theme.textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    post.status.name,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Spacer(),
                if (post.notify)
                  Icon(
                    Icons.notifications_active_outlined,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              post.title.isEmpty ? post.body : post.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.schedule, size: 14, color: scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  Formatters.shortDateTime(post.scheduledAt),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (post.status == ScheduledStatus.pending) ...[
                  TextButton.icon(
                    onPressed: () => ref
                        .read(calendarControllerProvider.notifier)
                        .markPublished(post),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Mark posted'),
                  ),
                  TextButton.icon(
                    onPressed: () => ref
                        .read(calendarControllerProvider.notifier)
                        .cancelEvent(post),
                    icon: const Icon(Icons.block_outlined, size: 16),
                    label: const Text('Cancel'),
                  ),
                ],
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () => _confirmDeleteEvent(context, ref, post),
                  icon: const Icon(Icons.delete_outline, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirms before removing a scheduled post — deleting is irreversible.
Future<void> _confirmDeleteEvent(
  BuildContext context,
  WidgetRef ref,
  ScheduledPost post,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete scheduled post?'),
      content: const Text('It will be removed from your calendar.'),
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
    await ref.read(calendarControllerProvider.notifier).deleteEvent(post);
  }
}
