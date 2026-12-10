import 'package:control_room/data/notifications/notification_backend.dart';
import 'package:control_room/data/sync/inbox_store.dart';
import 'package:control_room/domain/github/github_errors.dart';
import 'package:control_room/domain/inbox/inbox_error.dart';
import 'package:control_room/domain/inbox/inbox_item.dart';
import 'package:control_room/domain/inbox/inbox_notification_text.dart';
import 'package:control_room/features/inbox/inbox_controller.dart';
import 'package:control_room/features/inbox/inbox_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements InboxStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

class _FakeBackend implements NotificationBackend {
  _FakeBackend({this.granted = true, this.failing = false});

  bool granted;
  bool failing;
  int permissionRequests = 0;
  final List<int> shownIds = <int>[];

  @override
  Future<bool> permissionGranted() async => granted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    granted = true;
    return granted;
  }

  @override
  Future<void> showNow(int id, String title, String body) async {
    if (failing) throw StateError('the plugin is not available');
    shownIds.add(id);
  }
}

class _FakeReader implements InboxReader {
  _FakeReader(this.snapshot);

  InboxSnapshot snapshot;
  Object? error;
  int calls = 0;

  @override
  Future<InboxSnapshot> load(String repository, {bool forceRefresh = false}) async {
    calls++;
    if (error != null) throw error!;
    return snapshot;
  }
}

InboxItem _item(String id) => InboxItem(
      id: id,
      type: InboxItemType.ciFailure,
      title: 'A failed build',
      source: 'Build APK',
      sourcePath: '/repos/owner/repo/actions/runs/42',
      priority: InboxPriority.critical,
      confidence: InboxConfidence.confirmed,
    );

InboxSnapshot _snapshot({
  List<InboxItem> items = const <InboxItem>[],
  bool isCached = false,
  String? warning,
}) {
  return InboxSnapshot(
    repository: 'owner/repo',
    items: items,
    fetchedAt: DateTime.utc(2026, 12, 10),
    isCached: isCached,
    warning: warning,
  );
}

InboxController _controller({
  required InboxReader reader,
  required InboxStore store,
  required NotificationBackend backend,
  String? repository = 'owner/repo',
}) {
  return InboxController(
    repository: reader,
    store: store,
    backend: backend,
    text: InboxNotificationText(
      title: (item) => 'Control Room',
      body: (item) => item.title,
    ),
    notificationsEnabled: () => true,
    repositoryName: () => repository,
    clock: () => DateTime.utc(2026, 12, 10, 12),
  );
}

void main() {
  test('without a repository the screen says so and asks for nothing', () async {
    final reader = _FakeReader(_snapshot());
    final controller = _controller(
      reader: reader,
      store: _MemoryStore(),
      backend: _FakeBackend(),
      repository: null,
    );

    await controller.load();

    expect(controller.error, InboxErrorKind.noRepository);
    expect(reader.calls, isZero);
  });

  test('a read announces the new events once', () async {
    final reader = _FakeReader(_snapshot(items: <InboxItem>[_item('ci:1')]));
    final store = _MemoryStore();
    final backend = _FakeBackend();
    final controller = _controller(reader: reader, store: store, backend: backend);

    await controller.load();
    // The first sync is the silent baseline.
    expect(backend.shownIds, isEmpty);
    expect(controller.baselineCreated, isTrue);

    reader.snapshot = _snapshot(items: <InboxItem>[_item('ci:1'), _item('ci:2')]);
    await controller.load(manual: true);

    expect(backend.shownIds, hasLength(1));
    expect(controller.error, InboxErrorKind.none);
  });

  test('a cached copy never announces anything', () async {
    final reader = _FakeReader(
      _snapshot(items: <InboxItem>[_item('ci:1')], isCached: true, warning: 'offline'),
    );
    final backend = _FakeBackend();
    final controller = _controller(
      reader: reader,
      store: _MemoryStore(),
      backend: backend,
    );

    await controller.load(manual: true);

    expect(backend.shownIds, isEmpty);
    expect(controller.warning, 'offline');
    expect(controller.snapshot!.isCached, isTrue);
  });

  test('a failing notification does not fail the sync', () async {
    final reader = _FakeReader(_snapshot(items: <InboxItem>[_item('ci:1')]));
    final backend = _FakeBackend(failing: true);
    final controller = _controller(
      reader: reader,
      store: _MemoryStore(),
      backend: backend,
    );

    await controller.load();
    reader.snapshot = _snapshot(items: <InboxItem>[_item('ci:1'), _item('ci:2')]);
    await controller.load(manual: true);

    expect(controller.error, InboxErrorKind.none);
    expect(controller.hasItems, isTrue);
    expect(controller.notificationError, isNotNull);
  });

  test('a permission failure is shown as an error, not hidden behind the cache', () async {
    final reader = _FakeReader(_snapshot());
    reader.error = const GitHubApiException(statusCode: 401, message: 'Bad credentials');
    final controller = _controller(
      reader: reader,
      store: _MemoryStore(),
      backend: _FakeBackend(),
    );

    await controller.load(manual: true);

    expect(controller.error, InboxErrorKind.unauthorized);
    expect(controller.snapshot, isNull);
  });

  test('a missing token is not mistaken for a lost connection', () async {
    final reader = _FakeReader(_snapshot());
    reader.error = const GitHubApiException(
      statusCode: 0,
      message: 'Add a GitHub token before connecting.',
    );
    final controller = _controller(
      reader: reader,
      store: _MemoryStore(),
      backend: _FakeBackend(),
    );

    await controller.load(manual: true);

    expect(controller.error, InboxErrorKind.noToken);
  });

  test('the permission is only asked for when the owner asks', () async {
    final backend = _FakeBackend(granted: false);
    final controller = _controller(
      reader: _FakeReader(_snapshot()),
      store: _MemoryStore(),
      backend: backend,
    );

    await controller.load(manual: true);
    expect(backend.permissionRequests, isZero);
    expect(controller.permissionGranted, isFalse);

    await controller.requestPermission();

    expect(backend.permissionRequests, equals(1));
    expect(controller.permissionGranted, isTrue);
  });

  test('the list is not fetched again inside the refresh window', () async {
    final reader = _FakeReader(_snapshot());
    final controller = _controller(
      reader: reader,
      store: _MemoryStore(),
      backend: _FakeBackend(),
    );

    await controller.load();
    expect(reader.calls, equals(1));

    await controller.load();
    expect(reader.calls, equals(1));

    await controller.load(manual: true);
    expect(reader.calls, equals(2));
  });
}
