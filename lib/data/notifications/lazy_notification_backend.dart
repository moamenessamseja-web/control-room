/// A backend that starts the platform plugin only when it is really needed.
///
/// The plugin talks to the operating system, and an operating system that never answers must
/// not hold the screen. The real backend is therefore created on the first call, and a plugin
/// that fails to start falls back to the no-op backend.
library;

import 'notification_backend.dart';

class LazyNotificationBackend implements NotificationBackend {
  LazyNotificationBackend(this._factory);

  final Future<NotificationBackend> Function() _factory;

  Future<NotificationBackend>? _pending;

  Future<NotificationBackend> _resolve() {
    final pending = _pending;
    if (pending != null) return pending;
    final created = _factory();
    _pending = created;
    return created;
  }

  @override
  Future<bool> permissionGranted() async => (await _resolve()).permissionGranted();

  @override
  Future<bool> requestPermission() async => (await _resolve()).requestPermission();

  @override
  Future<void> showNow(int id, String title, String body) async =>
      (await _resolve()).showNow(id, title, body);
}
