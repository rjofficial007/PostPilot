import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/firebase_providers.dart';
import '../../../core/error/app_exceptions.dart';
import '../../../core/utils/friendly_errors.dart';
import '../../../core/widgets/splash_page.dart';
import '../../../core/widgets/showcase_components.dart';
import '../../../core/constants/platform_meta.dart';
import 'auth_providers.dart';

/// Google sign-in + anonymous guest entry, with account linking for guests
/// promoted later (Settings → Account).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<void>>(authControllerProvider, (_, next) {
      if (!mounted) return;
      next.whenOrNull(
        error: (error, _) {
          if (error is! AuthCancelledException) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(friendlyMessage(error))),
            );
          }
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final configured = ref.watch(firebaseConfiguredProvider);
    final busy = ref.watch(authControllerProvider).isLoading;
    return Scaffold(
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(28),
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                  child:
                                      AppLogo(size: 76, color: scheme.primary)),
                              const SizedBox(height: 18),
                              Text('PostPilot',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineLarge),
                              const SizedBox(height: 24),
                              Text('Create everywhere.\nStart with one idea.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineMedium),
                              const SizedBox(height: 13),
                              Text(
                                  'Turn your thoughts into platform-ready content with AI.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                      color: scheme.onSurfaceVariant)),
                              const SizedBox(height: 27),
                              Center(
                                  child: Container(
                                      width: 76,
                                      height: 66,
                                      decoration: BoxDecoration(
                                          border: Border.all(
                                              color: scheme.outlineVariant),
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                      child: Icon(Icons.lightbulb_outline,
                                          size: 30, color: scheme.primary))),
                              Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  child: Icon(Icons.keyboard_double_arrow_down,
                                      color: scheme.primary, size: 23)),
                              Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    for (final platform in PostPlatform.values)
                                      Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6),
                                          child:
                                              PlatformMark(platform, size: 35))
                                  ]),
                              const SizedBox(height: 30),
                              FilledButton.icon(
                                  onPressed: busy || !configured
                                      ? null
                                      : () => ref
                                          .read(authControllerProvider.notifier)
                                          .signInWithGoogle(),
                                  icon: busy
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2))
                                      : const _GoogleGlyph(),
                                  label: Text(busy
                                      ? 'Signing in…'
                                      : 'Continue with Google')),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                  onPressed: busy
                                      ? null
                                      : () => ref
                                          .read(authControllerProvider.notifier)
                                          .signInAsGuest(),
                                  child: const Text('Continue as guest')),
                              const SizedBox(height: 17),
                              Text(
                                  'Your drafts stay with your account. Guests can link Google later.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall),
                              if (!configured) ...[
                                const SizedBox(height: 13),
                                Text(
                                    'Firebase setup is required before sign-in and AI generation are available.',
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodySmall)
                              ],
                            ]))))));
  }
}

class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: const Text(
        'G',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: Color(0xFF4285F4),
        ),
      ),
    );
  }
}
