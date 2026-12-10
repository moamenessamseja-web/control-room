/// The storage the inbox needs between sessions.
///
/// It holds public GitHub data only: the last snapshot, the mark of the first sync and the
/// identity of the events the owner was already told about. The GitHub token never comes here.
library;

/// A small key and value store, so the inbox logic can be tested without a device.
abstract class InboxStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}
