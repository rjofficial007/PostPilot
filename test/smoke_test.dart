// Kernel-cache bootstrap: a minimal test that compiles only the Flutter
// framework (no app imports) so build/test_cache holds the framework dill.
// Subsequent test runs initialize from it and compile incrementally.
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('smoke: framework compiles and arithmetic works', () {
    expect(1 + 1, 2);
  });
}
