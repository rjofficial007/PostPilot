import 'package:material_ui/material_ui.dart';

/// Branded splash shown while the auth session resolves.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Honor the system reduced-motion setting: show a steady logo instead
    // of the looping pulse.
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final logo = AppLogo(
      size: 104,
      color: scheme.primary,
      iconColor: scheme.onPrimary,
    );
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (reduceMotion)
              logo
            else
              FadeTransition(
                opacity: Tween<double>(begin: 0.6, end: 1).animate(_pulse),
                child: logo,
              ),
            const SizedBox(height: 20),
            Text(
              'PostPilot',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'One idea. Every platform.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 25),
            const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5)),
          ],
        ),
      ),
    );
  }
}

/// The same embedded app icon used in the approved showcase.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    required this.size,
    required this.color,
    this.iconColor,
  });

  final double size;
  final Color color;

  /// Defaults to white; pass [ColorScheme.onPrimary] in dark mode.
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .22),
      child: Image.asset('assets/icon/postpilot_icon.png',
          width: size,
          height: size,
          semanticLabel: 'PostPilot',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.auto_awesome, size: size, color: color)),
    );
  }
}
