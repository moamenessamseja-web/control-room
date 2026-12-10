import 'package:control_room/data/notifications/inbox_notifier.dart';
import 'package:control_room/data/notifications/notification_backend.dart';
import 'package:control_room/data/sync/inbox_store.dart';
import 'package:control_room/domain/inbox/inbox_item.dart';
import 'package:control_room/domain/inbox/inbox_notification_text.dart';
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
    if (failing) throw StateError('the notification plugin is not available');
    shownIds.add(id);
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

InboxNotifier _notifier({
  required NotificationBackend backend,
  required InboxStore store,
  bool enabled = true,
}) {
  return InboxNotifier(
    backend: backend,
    store: store,
    enabled: () => enabled,
    text: InboxNotificationText(
      title: (item) => 'Control Room',
      body: (item) => item.title,
    ),
  );
}

void main() {
  test('the first sync is a silent baseline: nothing is announced', () async {
    final backend = _FakeBackend();
    final store = _MemoryStore();
    final notifier = _notifier(backend: backend, store: store);

    final outcome = await notifier.announce(
      repository: 'owner/repo',
      items: <InboxItem>[_item('ci:1'), _item('ci:2')],
    );

    expect(outcome.baselineCreated, isTrue);
    expect(outcome.announced, equals(0));
    expect(backend.shownIds, isEmpty);
    // The old events are recorded, so they are never announced later.
    expect(store.values[InboxNotifier.notifiedKey], contains('"ci:1"'));
    expect(store.values[InboxNotifier.notifiedKey], contains('"ci:2"'));
  });

  test('a new event after the baseline is announced once', () async {
    final backend = _FakeBackend();
    final store = _MemoryStore();
    final notifier = _notifier(backend: backend, store: store);

    await notifier.announce(repository: 'owner/repo', items: <InboxItem>[_item('ci:1')]);
    final outcome = await notifier.announce(
      repository: 'owner/repo',
      items: <InboxItem>[_item('ci:1'), _item('ci:2')],
    );

    expect(outcome.announced, 1);
    expect(outcome.baselineCreated, isFalse);
    expect(backend.shownIds, <int>[notificationId('ci:2')]);
  });

  test('the same event is never announced twice', () async {
    final backend = _FakeBackend();
    final store = _MemoryStore();
    final notifier = _notifier(backend: backend, store: store);

    await notifier.announce(repository: 'owner/repo', items: <InboxItem>[_item('ci:1')]);
    await notifier.announce(repository: 'owner/repo', items: <InboxItem>[_item('ci:2')]);
    final outcome = await notifier.announce(
      repository: 'owner/repo',
      items: <InboxItem>[_item('ci:1'), _item('ci:2')],
    );

    expect(outcome.announced, equals(0));
    expect(backend.shownIds, <int>[notificationId('ci:2')]);
  });

  test('the announced events survive a restart of the app', () async {
    final backend = _FakeBackend();
    final store = _MemoryStore();

    final first = _notifier(backend: backend, store: store);
    await first.announce(repository: 'owner/repo', items: <InboxItem>[_item('ci:1')]);
    await first.announce(repository: 'owner/repo', items: <InboxItem>[_item('ci:2')]);

    // The app is closed and opened again: the same store, a new notifier.
    final afterRestart = _notifier(backend: backend, store: store);
    final outcome = await afterRestart.announce(
      repository: 'owner/repo',
      items: <InboxItem>[_item('ci:1'), _item('ci:2')],
    );

    expect(outcome.announced, equals(0));
    expect(backend.shownIds, <int>[notificationId('ci:2')]);
  });

  test('a failing notification does not fail the sync and keeps the event', () async {
    final backend = _FakeBackend(failing: true);
    final store = _MemoryStore();
    final notifier = _notifier(backend: backend, store: store);

    await notifier.announce(repository: 'owner/repo', items: <InboxItem>[_item('ci:1')]);
    final outcome = await notifier.announce(
      repository: 'owner/repo',
      items: <InboxItem>[_item('ci:1'), _item('ci:2')],
    );

    expect(outcome.hasFailure, isTrue);
    expect(outcome.announced, equals(0));
    // The event was not announced, so it must not be recorded as announced.
    expect(store.values[InboxNotifier.notifiedKey]?.contains('"ci:2"') ?? false, isFalse);
  });

  test('without the system permission nothing is announced and nothing is recorded', () async {
    final backend = _FakeBackend(granted: false);
    final store = _MemoryStore();
    final notifier = _notifier(backend: backend, store: store);

    await notifier.announce(repository: 'owner/repo', items: <InboxItem>[_item('ci:1')]);
    final outcome = await notifier.announce(
      repository: 'owner/repo',
      items: <InboxItem>[_item('ci:1'), _item('ci:2')],
    );

    expect(outcome.permissionMissing, isTrue);
    expect(outcome.announced, equals(0));
    expect(backend.shownIds, isEmpty);
    expect(store.values[InboxNotifier.notifiedKey]?.contains('"ci:2"') ?? false, isFalse);
  });

  test('with the app preference off nothing is announced', () async {
    final backend = _FakeBackend();
    final store = _MemoryStore();
    final notifier = _notifier(backend: backend, store: store, enabled: false);

    await notifier.announce(repository: 'owner/repo', items: <InboxItem>[_item('ci:1')]);
    final outcome = await notifier.announce(
      repository: 'owner/repo',
      items: <InboxItem>[_item('ci:1'), _item('ci:2')],
    );

    expect(outcome.announced, equals(0));
    expect(backend.shownIds, isEmpty);
  });

  test('the baseline is per repository, but an announced event is never repeated', () async {
    final backend = _FakeBackend();
    final store = _MemoryStore();
    final notifier = _notifier(backend: backend, store: store);

    await notifier.announce(repository: 'owner/one', items: <InboxItem>[_item('ci:1')]);
    // The same event id in another repository is still the same event.
    final outcome = await notifier.announce(
      repository: 'owner/two',
      items: <InboxItem>[_item('ci:1'), _item('ci:2')],
    );

    expect(outcome.baselineCreated, isTrue);
    expect(outcome.announced, equals(0));
    expect(backend.shownIds, isEmpty);
  });

  test('the notification number of an event is stable', () {
    expect(notificationId('ci:42'), notificationId('ci:42'));
    expect(notificationId('ci:42') == notificationId('ci:43'), isFalse);
    expect(notificationId('ci:42') >= 0, isTrue);
  });
}
