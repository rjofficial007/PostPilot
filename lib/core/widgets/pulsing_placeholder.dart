import 'package:material_ui/material_ui.dart';

/// Subtle pulsing placeholder for in-flight list loads.
class PulsingPlaceholder extends StatefulWidget {
  const PulsingPlaceholder({
    super.key,
    this.height = 120,
    this.borderRadius = 10,
  });

  final double height;
  final double borderRadius;

  @override
  State<PulsingPlaceholder> createState() => _PulsingPlaceholderState();
}

class _PulsingPlaceholderState extends State<PulsingPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Respect reduced motion: hold a steady mid-opacity instead of pulsing.
    if (MediaQuery.of(context).disableAnimations) {
      return Opacity(
        opacity: 0.55,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        ),
      );
    }
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 0.75).animate(_controller),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      ),
    );
  }
}
