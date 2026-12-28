import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/platform_meta.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/showcase_components.dart';
import 'package:intl/intl.dart';
import '../domain/services/best_times.dart';
import 'calendar_providers.dart';

/// Date/time picker sheet with per-platform best-time suggestions (IST).
/// Returns true when the event was scheduled.
Future<bool> showScheduleSheet(
  BuildContext context, {
  required PostPlatform platform,
  required String title,
  required String body,
  String? generationId,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ScheduleSheet(
      platform: platform,
      title: title,
      body: body,
      generationId: generationId,
    ),
  );
  return result ?? false;
}

class _ScheduleSheet extends ConsumerStatefulWidget {
  const _ScheduleSheet({
    required this.platform,
    required this.title,
    required this.body,
    this.generationId,
  });

  final PostPlatform platform;
  final String title;
  final String body;
  final String? generationId;

  @override
  ConsumerState<_ScheduleSheet> createState() => _ScheduleSheetState();
}

class _ScheduleSheetState extends ConsumerState<_ScheduleSheet> {
  late DateTime _when = BestTimes.nextOccurrences(widget.platform).first;
  bool _notify = true;
  bool _saving = false;
  String? _error;
  late final _title = TextEditingController(text: widget.title);
  late final _body = TextEditingController(text: widget.body);
  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _day(DateTime day) => setState(() =>
      _when = DateTime(day.year, day.month, day.day, _when.hour, _when.minute));
  Future<void> _pickTime() async {
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_when));
    if (time != null && mounted) {
      setState(() => _when =
          DateTime(_when.year, _when.month, _when.day, time.hour, time.minute));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    bool same(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;
    return SafeArea(
        child: Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text('Schedule post',
                                style: theme.textTheme.titleLarge)),
                        IconButton(
                            tooltip: 'Close',
                            onPressed: _saving
                                ? null
                                : () => Navigator.pop(context, false),
                            icon: const Icon(Icons.close))
                      ]),
                      const SizedBox(height: 4),
                      Text('Plan when to share your content.',
                          style: theme.textTheme.bodySmall),
                      const SizedBox(height: 16),
                      Card(
                          child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      PlatformMark(widget.platform, size: 29),
                                      const SizedBox(width: 10),
                                      Text('${widget.platform.label} post',
                                          style: theme.textTheme.titleSmall)
                                    ]),
                                    const SizedBox(height: 10),
                                    if (widget.body.isNotEmpty)
                                      Text(widget.body,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall)
                                    else ...[
                                      TextField(
                                          controller: _title,
                                          decoration: const InputDecoration(
                                              labelText: 'Post title')),
                                      const SizedBox(height: 10),
                                      TextField(
                                          controller: _body,
                                          minLines: 2,
                                          maxLines: 5,
                                          decoration: const InputDecoration(
                                              labelText: 'Post content'))
                                    ],
                                  ]))),
                      const SectionLabel('Choose date'),
                      Wrap(spacing: 7, runSpacing: 7, children: [
                        ChoiceChip(
                            label: const Text('Today'),
                            selected: same(_when, now),
                            onSelected: (_) => _day(now)),
                        ChoiceChip(
                            label: const Text('Tomorrow'),
                            selected: same(_when, tomorrow),
                            onSelected: (_) => _day(tomorrow)),
                        ActionChip(
                            avatar: const Icon(Icons.calendar_month_outlined,
                                size: 16),
                            label: const Text('Pick a date'),
                            onPressed: _pickDateTime)
                      ]),
                      const SizedBox(height: 10),
                      Card(
                          child: ListTile(
                              leading: const Icon(Icons.calendar_month_outlined,
                                  size: 20),
                              title: Text(DateFormat.yMMMMd().format(_when),
                                  style: theme.textTheme.titleSmall),
                              trailing:
                                  const Icon(Icons.chevron_right, size: 19),
                              onTap: _pickDateTime)),
                      const SectionLabel('Choose time'),
                      Card(
                          child: ListTile(
                              leading: const Icon(Icons.schedule, size: 20),
                              title: Text(DateFormat.jm().format(_when),
                                  style: theme.textTheme.titleSmall),
                              trailing:
                                  const Icon(Icons.chevron_right, size: 19),
                              onTap: _pickTime)),
                      const SizedBox(height: 8),
                      Row(children: [
                        Icon(Icons.public,
                            size: 14, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Text('Device local time · ${_when.timeZoneName}',
                            style: theme.textTheme.bodySmall)
                      ]),
                      const SectionLabel('Suggested times'),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final time
                            in BestTimes.nextOccurrences(widget.platform))
                          ActionChip(
                              avatar: const Icon(Icons.bolt, size: 15),
                              label: Text(Formatters.shortDateTime(time)),
                              onPressed: () => setState(() => _when = time))
                      ]),
                      const SizedBox(height: 14),
                      Card(
                          child: SwitchListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              secondary: Icon(Icons.notifications_none,
                                  color: scheme.primary),
                              title: const Text('Remind me to publish',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                              subtitle: const Text(
                                  'Local notification at the scheduled time.',
                                  style: TextStyle(fontSize: 11)),
                              value: _notify,
                              onChanged: _saving
                                  ? null
                                  : (v) => setState(() => _notify = v))),
                      const SizedBox(height: 13),
                      Text(
                          'This saves a draft and optional reminder. It does not automatically publish or connect a social account.',
                          style: theme.textTheme.bodySmall),
                      const SizedBox(height: 16),
                      PrimaryAction(
                          label: 'Schedule post',
                          icon: Icons.calendar_month_outlined,
                          busy: _saving,
                          onPressed: _save),
                      if (_error != null) InlineError(_error!),
                    ]))));
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    _day(date);
  }

  Future<void> _save() async {
    if (!_when.isAfter(DateTime.now())) {
      setState(() => _error = 'Choose a future date and time.');
      return;
    }
    if (_body.text.trim().isEmpty) {
      setState(() => _error = 'Add post content before scheduling.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await ref.read(calendarControllerProvider.notifier).schedule(
          platform: widget.platform,
          title: _title.text,
          body: _body.text,
          scheduledAt: _when,
          notify: _notify,
          generationId: widget.generationId,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = ref.read(calendarControllerProvider).error ??
            'Could not schedule this post. Try again.';
      });
    }
  }
}
