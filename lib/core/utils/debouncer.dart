import 'dart:async';

/// Trailing-edge debouncer used for history search and other keystroke
/// driven work.
class Debouncer {
  Debouncer({this.delay = const Duration(milliseconds: 300)});

  final Duration delay;
  Timer? _timer;

  void call(VoidCallbackLike action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}

typedef VoidCallbackLike = void Function();
