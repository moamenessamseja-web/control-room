/// The seam between the app and the operating system notifications.
///
/// Everything that talks to the plugin lives behind this interface, so the inbox can be tested
/// with a fake and a failing plugin can never break a sync.
library;

/// The notifications the inbox can show.
abstract class NotificationBackend {
  /// Whether the operating system currently allows notifications.
  Future<bool> permissionGranted();

  /// Asks the operating system for the notification permission. Returns the state afterwards.
  Future<bool> requestPermission();

  /// Shows one notification now. The id is stable, so the same event replaces its own
  /// notification instead of piling up.
  Future<void> showNow(int id, String title, String body);
}

/// Used when the platform plugin is not available: nothing is shown and the app keeps working.
class NoopNotificationBackend implements NotificationBackend {
  const NoopNotificationBackend();

  @override
  Future<bool> permissionGranted() async => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> showNow(int id, String title, String body) async {}
}
