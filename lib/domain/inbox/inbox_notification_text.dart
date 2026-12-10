/// The text of a notification about one inbox item.
///
/// The words are built by the user interface, so the notification follows the language of the
/// app and never repeats a second table of strings.
library;

import 'inbox_item.dart';

class InboxNotificationText {
  const InboxNotificationText({required this.title, required this.body});

  final String Function(InboxItem item) title;
  final String Function(InboxItem item) body;
}
