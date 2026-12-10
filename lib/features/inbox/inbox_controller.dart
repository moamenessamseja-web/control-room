/// The state of the inbox screen: the items, what happened on the last attempt, and whether the
/// owner may be told about a new event.
///
/// The controller never polls. The list is read when the screen opens (at most once per
/// [refreshWindow]) and when the owner pulls it down.
library;

import 'package:flutter/foundation.dart';

import '../../data/notifications/inbox_notifier.dart';
import '../../data/notifications/notification_backend.dart';
import '../../data/sync/inbox_store.dart';
import '../../domain/inbox/inbox_error.dart';
import '../../domain/inbox/inbox_item.dart';
import '../../domain/inbox/inbox_notification_text.dart';
import 'inbox_repository.dart';

class InboxController extends ChangeNotifier {
  InboxController({
    required InboxReader repository,
    required InboxStore store,
    required NotificationBackend backend,
    required InboxNotificationText text,
    required bool Function() notificationsEnabled,
    required String? Function() repositoryName,
    DateTime Function()? clock,
  })  : _repository = repository,
        _store = store,
        _backend = backend,
        _notificationsEnabled = notificationsEnabled,
        _repositoryName = repositoryName,
        _now = clock ?? DateTime.now {
    _notifier = InboxNotifier(
      backend: backend,
      store: store,
      enabled: notificationsEnabled,
      text: text,
    );
  }

  /// The window in which the list is not fetched again automatically.
  static const Duration refreshWindow = Duration(seconds: 30);

  final InboxReader _repository;
  final InboxStore _store;
  final NotificationBackend _backend;
  final bool Function() _notificationsEnabled;
  final String? Function() _repositoryName;
  final DateTime Function() _now;

  late final InboxNotifier _notifier;

  InboxSnapshot? _snapshot;
  InboxErrorKind _error = InboxErrorKind.none;
  String? _warning;
  String? _notificationError;
  bool _loading = false;
  bool _permissionGranted = false;
  bool _permissionRequested = false;
  bool _baselineCreated = false;

  InboxSnapshot? get snapshot => _snapshot;
  InboxErrorKind get error => _error;

  /// Set when the items shown are the cached ones because the network failed.
  String? get warning => _warning;

  /// Set when a notification failed. The sync itself still succeeded.
  String? get notificationError => _notificationError;

  bool get isLoading => _loading;
  bool get permissionGranted => _permissionGranted;
  bool get permissionRequested => _permissionRequested;

  /// True when the last sync created the silent baseline, so nothing was announced.
  bool get baselineCreated => _baselineCreated;

  bool get hasItems => _snapshot != null && _snapshot!.items.isNotEmpty;

  /// True when the app preference lets the inbox announce new events.
  bool get notificationsEnabled => _notificationsEnabled();

  /// Reads the system permission. A platform that cannot answer is treated as "not granted",
  /// because the app must not claim a permission it did not see.
  Future<void> refreshPermission() async {
    var granted = false;
    try {
      granted = await _backend.permissionGranted();
    } catch (_) {
      granted = false;
    }
    if (granted == _permissionGranted) return;
    _permissionGranted = granted;
    notifyListeners();
  }

  /// Loads the items. An automatic load is skipped when the list was read less than
  /// [refreshWindow] ago; a manual load always asks the network.
  Future<void> load({bool manual = false}) async {
    final name = _repositoryName();
    if (name == null || name.trim().isEmpty) {
      _error = InboxErrorKind.noRepository;
      _snapshot = null;
      notifyListeners();
      return;
    }
    final repository = name.trim();
    if (!manual && await _withinRefreshWindow(repository)) {
      return;
    }
    _loading = true;
    _error = InboxErrorKind.none;
    notifyListeners();
    try {
      final snapshot = await _repository.load(repository, forceRefresh: true);
      _snapshot = snapshot;
      _warning = snapshot.warning;
      await _store.write(_lastFetchKey(repository), _now().toUtc().toIso8601String());
      // Only a real read from GitHub can announce an event: a cached copy never does.
      if (!snapshot.isCached) {
        await _announce(repository, snapshot.items);
      }
    } catch (error) {
      _error = InboxErrorKind.of(error);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Asks the operating system for the notification permission. The question is only asked
  /// because the owner asked for it.
  Future<void> requestPermission() async {
    var granted = false;
    try {
      granted = await _backend.requestPermission();
    } catch (_) {
      granted = false;
    }
    _permissionRequested = true;
    _permissionGranted = granted;
    notifyListeners();
  }

  Future<void> _announce(String repository, List<InboxItem> items) async {
    try {
      final outcome = await _notifier.announce(repository: repository, items: items);
      _baselineCreated = outcome.baselineCreated;
      _notificationError = outcome.failure;
      if (outcome.permissionMissing) _permissionGranted = false;
    } catch (error) {
      // A failing notification never fails the sync that found the event.
      _notificationError = error.toString();
    }
  }

  String _lastFetchKey(String repository) =>
      'control_room.inbox.last_fetch.v1.${repository.toLowerCase()}';

  Future<bool> _withinRefreshWindow(String repository) async {
    final raw = await _store.read(_lastFetchKey(repository));
    final last = DateTime.tryParse(raw ?? '');
    if (last == null) return false;
    final elapsed = _now().toUtc().difference(last.toUtc());
    return elapsed >= Duration.zero && elapsed < refreshWindow;
  }
}
