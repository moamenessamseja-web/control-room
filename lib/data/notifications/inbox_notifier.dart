/// Decides which events the owner has to be told about, and tells them once.
///
/// The rules are the ones of the task card:
///   * the first sync of a repository records every current item as seen and shows nothing, so
///     the first install never floods the owner with the history;
///   * after that, only an event whose identity was never recorded is announced;
///   * an event is recorded only when the notification was really handed to the operating
///     system, so a missing permission or a failing plugin never loses the event;
///   * a failing notification never fails the sync that found the event.
library;

import '../../domain/inbox/inbox_item.dart';
import '../../domain/inbox/inbox_notification_text.dart';
import '../sync/inbox_store.dart';
import 'notification_backend.dart';
import 'notified_events.dart';

/// What one round of announcing did.
class InboxNotifyOutcome {
  const InboxNotifyOutcome({
    required this.announced,
    required this.skipped,
    required this.baselineCreated,
    this.failure,
    this.permissionMissing = false,
  });

  /// How many notifications were really shown.
  final int announced;

  /// How many new events were not announced: the app preference was off, the system permission
  /// was missing, or the notification failed.
  final int skipped;

  /// True when this round created the silent baseline.
  final bool baselineCreated;

  /// The reason the last notification failed, when it failed.
  final String? failure;

  /// True when the system permission was not granted, so nothing could be shown.
  final bool permissionMissing;

  bool get hasFailure => failure != null;
}

class InboxNotifier {
  InboxNotifier({
    required NotificationBackend backend,
    required InboxStore store,
    required bool Function() enabled,
    required InboxNotificationText text,
  })  : _backend = backend,
        _store = store,
        _enabled = enabled,
        _text = text;

  /// The key of the set of the events the owner was already told about. It is not bound to one
  /// repository: an event identity already contains its repository.
  static const String notifiedKey = 'control_room.inbox.notified.v1';

  /// The key that marks the silent baseline of one repository.
  static String baselineKey(String repository) =>
      'control_room.inbox.baseline.v1.' + repository.trim().toLowerCase();

  final NotificationBackend _backend;
  final InboxStore _store;
  final bool Function() _enabled;
  final InboxNotificationText _text;

  /// Announces the items that were never announced before.
  Future<InboxNotifyOutcome> announce({
    required String repository,
    required List<InboxItem> items,
  }) async {
    final notified = NotifiedEvents.fromJson(await _store.read(notifiedKey));
    final baselineDone = (await _store.read(baselineKey(repository))) != null;

    final fresh = <InboxItem>[];
    for (final item in items) {
      if (!notified.contains(item.id)) fresh.add(item);
    }

    if (!baselineDone) {
      // The first sync is a silent baseline: the current items are recorded, never announced.
      for (final item in fresh) {
        notified.remember(item.id);
      }
      await _store.write(baselineKey(repository), '1');
      await _store.write(notifiedKey, notified.toJson());
      return InboxNotifyOutcome(
        announced: 0,
        skipped: fresh.length,
        baselineCreated: true,
      );
    }

    if (fresh.isEmpty) {
      return const InboxNotifyOutcome(announced: 0, skipped: 0, baselineCreated: false);
    }

    if (!_enabled()) {
      // The owner turned the app preference off: nothing is shown and nothing is recorded, so
      // the event is still waiting when the preference is turned back on.
      return InboxNotifyOutcome(
        announced: 0,
        skipped: fresh.length,
        baselineCreated: false,
      );
    }

    var granted = false;
    try {
      granted = await _backend.permissionGranted();
    } catch (_) {
      granted = false;
    }
    if (!granted) {
      // Without the system permission nothing can be shown. The events stay unannounced.
      return InboxNotifyOutcome(
        announced: 0,
        skipped: fresh.length,
        baselineCreated: false,
        permissionMissing: true,
      );
    }

    var announced = 0;
    String? failure;
    for (final item in fresh) {
      try {
        await _backend.showNow(
          notificationId(item.id),
          _text.title(item),
          _text.body(item),
        );
        notified.remember(item.id);
        announced++;
      } catch (error) {
        // A failing notification is reported, but the sync that found the event still succeeds.
        failure = error.toString();
        break;
      }
    }
    await _store.write(notifiedKey, notified.toJson());
    return InboxNotifyOutcome(
      announced: announced,
      skipped: fresh.length - announced,
      baselineCreated: false,
      failure: failure,
    );
  }
}

/// A stable number for one event, so the same event replaces its own notification on the
/// phone instead of piling up a new one.
int notificationId(String eventId) {
  var hash = 0x811c9dc5;
  for (final unit in eventId.codeUnits) {
    hash = (hash ^ unit) & 0x7fffffff;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}
