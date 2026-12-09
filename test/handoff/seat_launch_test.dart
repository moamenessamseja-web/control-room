import 'package:control_room/domain/handoff/seat_launch.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeExternalLinkLauncher implements ExternalLinkLauncher {
  FakeExternalLinkLauncher({this.result = true, this.error});

  final bool result;
  final Object? error;
  Uri? lastUri;

  @override
  Future<bool> launch(Uri uri) async {
    lastUri = uri;
    if (error != null) throw error!;
    return result;
  }
}

void main() {
  test('reports a missing target without calling the platform launcher', () async {
    final launcher = FakeExternalLinkLauncher();
    final result = await SeatLaunchCoordinator(launcher).open('');

    expect(result.status, SeatLaunchStatus.noLink);
    expect(launcher.lastUri, isNull);
  });

  test('reports success only when the platform confirms opening', () async {
    final launcher = FakeExternalLinkLauncher(result: true);
    final result = await SeatLaunchCoordinator(launcher).open('https://example.com');

    expect(result.status, SeatLaunchStatus.opened);
    expect(launcher.lastUri?.host, 'example.com');
  });

  test('reports a false platform result as failure', () async {
    final launcher = FakeExternalLinkLauncher(result: false);
    final result = await SeatLaunchCoordinator(launcher).open('app://seat');

    expect(result.status, SeatLaunchStatus.failed);
  });

  test('converts platform exceptions into failure instead of success', () async {
    final launcher = FakeExternalLinkLauncher(error: StateError('not available'));
    final result = await SeatLaunchCoordinator(launcher).open('app://seat');

    expect(result.status, SeatLaunchStatus.failed);
  });

  test('rejects a value without a URI scheme', () async {
    final launcher = FakeExternalLinkLauncher();
    final result = await SeatLaunchCoordinator(launcher).open('not a uri');

    expect(result.status, SeatLaunchStatus.failed);
    expect(launcher.lastUri, isNull);
  });
}
