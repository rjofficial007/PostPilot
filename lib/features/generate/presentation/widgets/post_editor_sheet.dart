import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../../core/widgets/showcase_components.dart';
import '../../../../core/utils/friendly_errors.dart';

import '../../../../core/constants/platform_meta.dart';
import '../../domain/entities/generation.dart';

/// Opens an editable, platform-aware editor for one post. Returns the
/// updated [GeneratedPost] (null when cancelled).
Future<GeneratedPost?> showPostEditor(
  BuildContext context,
  GeneratedPost post, {
  Future<GeneratedPost> Function(GeneratedPost draft, String instruction)?
      onImprove,
}) {
  return showModalBottomSheet<GeneratedPost>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PostEditorSheet(post: post, onImprove: onImprove),
  );
}

class _TextFieldSpec {
  _TextFieldSpec({
    required this.controller,
    required this.label,
    this.maxLines = 4,
    this.maxLength,
  });

  final TextEditingController controller;
  final String label;
  final int maxLines;
  final int? maxLength;
}

class _PostEditorSheet extends StatefulWidget {
  const _PostEditorSheet({required this.post, this.onImprove});
  final Future<GeneratedPost> Function(GeneratedPost draft, String instruction)?
      onImprove;

  final GeneratedPost post;

  @override
  State<_PostEditorSheet> createState() => _PostEditorSheetState();
}

class _PostEditorSheetState extends State<_PostEditorSheet> {
  late List<_TextFieldSpec> _textFields;
  late _TextFieldSpec? _hashtagField;
  late List<_TextFieldSpec> _listRows; // thread tweets / slides
  late String _listRowLabel;
  late bool _usesListRows;
  late TextEditingController _nameField;

  @override
  void initState() {
    super.initState();
    _loadFields(widget.post);
  }

  bool _busy = false;
  String? _error;
  void _loadFields(GeneratedPost post) {
    _textFields = [];
    _hashtagField = post.hashtags.isNotEmpty || _platformHasHashtags(post)
        ? _TextFieldSpec(
            controller: TextEditingController(text: post.hashtags.join(' ')),
            label: 'Hashtags (space separated)',
            maxLines: 2,
          )
        : null;
    _nameField = TextEditingController(text: post.planTheme ?? '');

    switch (post.platform) {
      case PostPlatform.x:
        _usesListRows =
            post.threadTweets != null && post.threadTweets!.length > 1;
        _listRowLabel = 'Tweet';
        _listRows = [
          for (final tweet
              in _usesListRows ? post.threadTweets! : [post.singleText ?? ''])
            _TextFieldSpec(
              controller: TextEditingController(text: tweet),
              label: 'Tweet',
              maxLines: 4,
              maxLength: 280,
            ),
        ];
        if (!_usesListRows) {
          _textFields.add(
            _TextFieldSpec(
              controller: _listRows.single.controller,
              label: 'Post (≤ 280 chars)',
              maxLines: 5,
              maxLength: 280,
            ),
          );
        }
      case PostPlatform.linkedin:
        _usesListRows = false;
        _listRows = [];
        _textFields.addAll([
          _TextFieldSpec(
            controller: TextEditingController(text: post.hook ?? ''),
            label: 'Hook (first line)',
            maxLines: 2,
          ),
          _TextFieldSpec(
            controller: TextEditingController(text: post.body ?? ''),
            label: 'Body',
            maxLines: 8,
          ),
          _TextFieldSpec(
            controller: TextEditingController(text: post.takeaway ?? ''),
            label: 'Takeaway',
            maxLines: 2,
          ),
        ]);
      case PostPlatform.instagram:
        _usesListRows = (post.carouselSlides?.length ?? 0) > 0;
        _listRowLabel = 'Slide';
        _listRows = [
          for (final slide in post.carouselSlides ?? const <String>[])
            _TextFieldSpec(
              controller: TextEditingController(text: slide),
              label: 'Slide',
              maxLines: 2,
            ),
        ];
        _textFields.add(
          _TextFieldSpec(
            controller: TextEditingController(text: post.caption ?? ''),
            label: 'Caption',
            maxLines: 8,
          ),
        );
      case PostPlatform.threads:
      case PostPlatform.facebook:
        _usesListRows = false;
        _listRows = [];
        _textFields.add(
          _TextFieldSpec(
            controller: TextEditingController(text: post.message ?? ''),
            label: 'Post',
            maxLines: 8,
          ),
        );
    }
  }

  static bool _platformHasHashtags(GeneratedPost post) =>
      post.platform == PostPlatform.linkedin ||
      post.platform == PostPlatform.instagram;

  @override
  void dispose() {
    for (final f in _textFields) {
      f.controller.dispose();
    }
    for (final f in _listRows) {
      f.controller.dispose();
    }
    _hashtagField?.controller.dispose();
    _nameField.dispose();
    super.dispose();
  }

  Future<void> _improve(String instruction) async {
    if (_busy || widget.onImprove == null) return;
    final draft = _buildUpdatedPost();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await widget.onImprove!(draft, instruction);
      if (!mounted) return;
      for (final f in [..._textFields, ..._listRows]) {
        f.controller.dispose();
      }
      _hashtagField?.controller.dispose();
      _nameField.dispose();
      setState(() => _loadFields(updated));
    } catch (e) {
      if (mounted) setState(() => _error = friendlyMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _addListRow() {
    setState(() {
      _listRows.add(
        _TextFieldSpec(
          controller: TextEditingController(),
          label: _listRowLabel,
          maxLines: 3,
          maxLength: widget.post.platform == PostPlatform.x ? 280 : null,
        ),
      );
    });
  }

  void _removeListRow(int index) {
    setState(() => _listRows.removeAt(index));
  }

  GeneratedPost _buildUpdatedPost() {
    final post = widget.post;
    final hashtags = _hashtagField == null
        ? post.hashtags
        : _hashtagField!.controller.text
            .split(RegExp(r'[\s,]+'))
            .where((t) => t.isNotEmpty)
            .toList();

    switch (post.platform) {
      case PostPlatform.x:
        if (_usesListRows) {
          final tweets = _listRows
              .map((r) => r.controller.text.trim())
              .where((t) => t.isNotEmpty)
              .toList();
          return post.copyWith(
            singleText: null,
            threadTweets:
                tweets.length > 1 ? tweets : [tweets.firstOrNull ?? ''],
          );
        }
        return post.copyWith(
            singleText: _textFields.first.controller.text.trim());
      case PostPlatform.linkedin:
        return post.copyWith(
          hook: _textFields[0].controller.text.trim(),
          body: _textFields[1].controller.text.trim(),
          takeaway: _textFields[2].controller.text.trim(),
          hashtags: hashtags,
        );
      case PostPlatform.instagram:
        final slides = _usesListRows
            ? _listRows
                .map((r) => r.controller.text.trim())
                .where((t) => t.isNotEmpty)
                .toList()
            : null;
        return post.copyWith(
          caption: _textFields.first.controller.text.trim(),
          carouselSlides: slides,
          hashtags: hashtags,
        );
      case PostPlatform.threads:
      case PostPlatform.facebook:
        return post.copyWith(message: _textFields.first.controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(10),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: Row(
                    children: [
                      PlatformMark(widget.post.platform, size: 30),
                      const SizedBox(width: 10),
                      Text(
                        'Edit post',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      TextButton(
                          onPressed: _busy
                              ? null
                              : () => Navigator.of(context)
                                  .pop(_buildUpdatedPost()),
                          child: const Text('Save')),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      if (widget.post.planTheme != null)
                        _field(
                          controller: _nameField,
                          label: 'Day theme',
                          maxLines: 1,
                        ),
                      for (final spec in _textFields)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _field(
                            controller: spec.controller,
                            label: spec.label,
                            maxLines: spec.maxLines,
                            maxLength: spec.maxLength,
                          ),
                        ),
                      if (_usesListRows)
                        for (var i = 0; i < _listRows.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: _field(
                                    controller: _listRows[i].controller,
                                    label: '$_listRowLabel ${i + 1}',
                                    maxLines: _listRows[i].maxLines,
                                    maxLength: _listRows[i].maxLength,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove',
                                  onPressed: () => _removeListRow(i),
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      if (_usesListRows)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _addListRow,
                            icon: const Icon(Icons.add, size: 18),
                            label: Text('Add $_listRowLabel'.toLowerCase()),
                          ),
                        ),
                      if (_hashtagField != null)
                        _field(
                          controller: _hashtagField!.controller,
                          label: _hashtagField!.label,
                          maxLines: 2,
                        ),
                      const SizedBox(height: 10),
                      Text(
                          '${_buildUpdatedPost().primaryText.length} characters · ${widget.post.platform.label}',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall),
                      if (widget.onImprove != null) ...[
                        const SizedBox(height: 16),
                        Card(
                            color: theme.colorScheme.primaryContainer,
                            child: Padding(
                                padding: const EdgeInsets.all(13),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(children: [
                                        Icon(Icons.auto_awesome_outlined,
                                            size: 19,
                                            color: theme.colorScheme.primary),
                                        const SizedBox(width: 8),
                                        const Text('Improve with AI',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w700))
                                      ]),
                                      const SizedBox(height: 8),
                                      Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            for (final instruction in [
                                              'Make it more engaging',
                                              'Shorten',
                                              'Professional tone'
                                            ])
                                              ActionChip(
                                                  label: Text(instruction),
                                                  onPressed: _busy
                                                      ? null
                                                      : () =>
                                                          _improve(instruction))
                                          ]),
                                      if (_busy)
                                        const Padding(
                                            padding: EdgeInsets.only(top: 10),
                                            child: LinearProgressIndicator()),
                                      if (_error != null) InlineError(_error!),
                                    ]))),
                      ],
                    ],
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                              onPressed: _busy
                                  ? null
                                  : () => Navigator.of(context)
                                      .pop(_buildUpdatedPost()),
                              child: const Text('Save changes')),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(
                                child: OutlinedButton.icon(
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(
                                          text:
                                              _buildUpdatedPost().primaryText));
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(
                                              content:
                                                  Text('Copied to clipboard')));
                                    },
                                    icon: const Icon(Icons.copy_outlined,
                                        size: 16),
                                    label: const Text('Copy post'))),
                            if (widget.onImprove != null) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                  child: OutlinedButton.icon(
                                      onPressed: _busy
                                          ? null
                                          : () => _improve(
                                              'Create a fresh variant'),
                                      icon:
                                          const Icon(Icons.autorenew, size: 16),
                                      label: const Text('Regenerate')))
                            ]
                          ]),
                        ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required int maxLines,
    int? maxLength,
  }) {
    return TextField(
      controller: controller,
      enabled: !_busy,
      onChanged: (_) => setState(() {}),
      maxLines: maxLines,
      maxLength: maxLength,
      buildCounter: maxLength == null
          ? null
          : (
              context, {
              required currentLength,
              required isFocused,
              required maxLength,
            }) =>
              Text(
                '$currentLength/$maxLength',
                style: Theme.of(context).textTheme.labelSmall,
              ),
      decoration: InputDecoration(labelText: label),
    );
  }
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
