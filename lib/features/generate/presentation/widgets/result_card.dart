import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/platform_meta.dart';
import '../../../../core/widgets/showcase_components.dart';
import '../../domain/entities/generation.dart';
import '../../domain/entities/post_image.dart';

/// One platform's generated post: native rendering + actions. Callbacks
/// may be null to hide the corresponding action (plan-day cards).
class ResultCard extends StatefulWidget {
  const ResultCard({
    super.key,
    required this.post,
    required this.onCopy,
    required this.onShare,
    required this.onOpen,
    this.onEdit,
    this.onRegenerate,
    this.onSchedule,
    this.onGenerateImage,
    this.onShareImage,
    this.image,
    this.regenerating = false,
    this.imageBusy = false,
  });

  final GeneratedPost post;
  final VoidCallback? onEdit;
  final VoidCallback? onRegenerate;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onOpen;
  final VoidCallback? onSchedule;

  /// Image generation for this post (null → hides the action, e.g. while
  /// a previous image already exists the button reads "Regenerate").
  final VoidCallback? onGenerateImage;
  final VoidCallback? onShareImage;
  final GeneratedImage? image;
  final bool regenerating;
  final bool imageBusy;

  @override
  State<ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<ResultCard> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final theme = Theme.of(context);
    final long = post.primaryText.length > 220;
    return Card(
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 0),
              child: Row(children: [
                PlatformMark(post.platform, size: 30),
                const SizedBox(width: 9),
                Expanded(
                    child: Text(post.platform.label,
                        style: theme.textTheme.titleSmall)),
                Text('${post.primaryText.length} chars',
                    style: theme.textTheme.labelSmall),
                PopupMenuButton<String>(
                    tooltip: 'More post actions',
                    onSelected: (value) {
                      switch (value) {
                        case 'open':
                          widget.onOpen();
                        case 'image':
                          widget.onGenerateImage?.call();
                        case 'share-image':
                          widget.onShareImage?.call();
                      }
                    },
                    itemBuilder: (_) => [
                          const PopupMenuItem(
                              value: 'open', child: Text('Open in platform')),
                          if (widget.onGenerateImage != null)
                            PopupMenuItem(
                                value: 'image',
                                enabled: !widget.imageBusy,
                                child: Text(widget.image == null
                                    ? 'Generate AI image'
                                    : 'Regenerate image')),
                          if (widget.image != null &&
                              widget.onShareImage != null)
                            const PopupMenuItem(
                                value: 'share-image',
                                child: Text('Share image'))
                        ]),
              ])),
          Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: long && !_expanded
                  ? Text(post.primaryText,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium)
                  : _PostBody(post: post)),
          if (long)
            Padding(
                padding: const EdgeInsets.only(left: 5),
                child: TextButton(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(_expanded ? 'View less' : 'View more',
                        style: const TextStyle(fontSize: 12)))),
          if (widget.imageBusy)
            const Padding(padding: EdgeInsets.all(14), child: _ImageSkeleton())
          else if (widget.image != null)
            Padding(
                padding: const EdgeInsets.all(14),
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220),
                        child: Image.memory(widget.image!.bytes,
                            width: double.infinity, fit: BoxFit.cover)))),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Wrap(children: [
                if (widget.onEdit != null)
                  _CardAction(
                      icon: Icons.edit_outlined,
                      label: 'Edit',
                      onTap: widget.onEdit!),
                if (widget.regenerating)
                  const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2)))
                else if (widget.onRegenerate != null)
                  _CardAction(
                      icon: Icons.autorenew_rounded,
                      label: 'Regenerate',
                      onTap: widget.onRegenerate!),
              ])),
          const Divider(),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                        child: _CardAction(
                            icon: Icons.copy_outlined,
                            label: 'Copy',
                            onTap: widget.onCopy)),
                    Flexible(
                        child: _CardAction(
                            icon: Icons.share_outlined,
                            label: 'Share',
                            onTap: widget.onShare)),
                    if (widget.onSchedule != null)
                      Flexible(
                          child: _CardAction(
                              icon: Icons.calendar_month_outlined,
                              label: 'Schedule',
                              onTap: widget.onSchedule!)),
                  ])),
        ]));
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }
}

/// Platform-native body rendering.
class _PostBody extends StatelessWidget {
  const _PostBody({required this.post});

  final GeneratedPost post;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    switch (post.platform) {
      case PostPlatform.x:
        final tweets = post.threadTweets;
        if (tweets != null && tweets.isNotEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < tweets.length; i++) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: theme.textTheme.labelSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tweets[i],
                        style:
                            theme.textTheme.bodyMedium?.copyWith(height: 1.35),
                      ),
                    ),
                  ],
                ),
                if (i != tweets.length - 1)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(height: 1),
                  ),
              ],
            ],
          );
        }
        return Text(
          post.singleText ?? '',
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
        );
      case PostPlatform.linkedin:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (post.hook?.isNotEmpty ?? false)
              Text(
                post.hook!,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
            if (post.body?.isNotEmpty ?? false) ...[
              const SizedBox(height: 10),
              Text(
                post.body!,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
            ],
            if (post.takeaway?.isNotEmpty ?? false) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '💡 ${post.takeaway}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (post.hashtags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                post.hashtags.join(' '),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        );
      case PostPlatform.instagram:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              post.caption ?? '',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
            if (post.hashtags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                post.hashtags.join(' '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ],
            if (post.carouselSlides?.isNotEmpty ?? false) ...[
              const SizedBox(height: 14),
              Text(
                'Carousel outline',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              for (final slide in post.carouselSlides!)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('  📄  '),
                      Expanded(
                        child: Text(
                          slide,
                          style:
                              theme.textTheme.bodySmall?.copyWith(height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        );
      case PostPlatform.threads:
      case PostPlatform.facebook:
        return Text(
          post.message ?? '',
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
        );
    }
  }
}

/// Placeholder shown while the image model is painting.
class _ImageSkeleton extends StatefulWidget {
  const _ImageSkeleton();

  @override
  State<_ImageSkeleton> createState() => _ImageSkeletonState();
}

class _ImageSkeletonState extends State<_ImageSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, _) {
        final t = _shimmer.value;
        return Container(
          height: 140,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color:
                scheme.surfaceContainerHighest.withValues(alpha: .45 + .35 * t),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.image_outlined,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                'Painting your image…',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }
}
