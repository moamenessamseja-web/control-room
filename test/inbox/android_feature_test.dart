import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Android part of the notifications is native: the permissions, the receivers, the
/// desugaring and the keep rules are injected by tool/ci_android.sh in CI. The feature line
/// in tool/android_features.txt is what asks for that injection, so it must stay there.
void main() {
  test('the notifications feature is asked for in the Android injection', () {
    final file = File('tool/android_features.txt');
    expect(file.existsSync(), isTrue);

    final features = file
        .readAsStringSync()
        .split('\n')
        .map((line) => line.split('#').first.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    expect(features, contains('notifications'));
  });

  test('the injection script knows the notifications feature', () {
    final script = File('tool/ci_android.sh').readAsStringSync();
    expect(script.contains('inject_notifications'), isTrue);
    expect(script.contains('POST_NOTIFICATIONS'), isTrue);
  });
}
