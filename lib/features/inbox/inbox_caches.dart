/// The caches the inbox reads through.
///
/// They are the same storage the app already opened at start-up, so the inbox adds no second
/// store and no second platform channel. The keys of the task and CI caches are the ones the
/// other screens already use, so both screens read the same cached data.
library;

import '../../data/actions/actions_cache.dart';
import '../../data/storage.dart';
import '../../data/sync/inbox_store.dart';
import '../tasks/task_repository.dart';

/// The task cache on the storage of the app.
class StorageTaskCache implements TaskCache {
  StorageTaskCache(this._storage);

  final KeyValueStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key);

  @override
  Future<void> write(String key, String value) => _storage.write(key, value);
}

/// The Actions cache on the storage of the app.
class StorageActionsCache implements ActionsCache {
  StorageActionsCache(this._storage);

  final KeyValueStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key);

  @override
  Future<void> write(String key, String value) => _storage.write(key, value);
}

/// The inbox storage on the storage of the app: the last snapshot, the mark of the first sync
/// and the identity of the events the owner was already told about.
class StorageInboxStore implements InboxStore {
  StorageInboxStore(this._storage);

  final KeyValueStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key);

  @override
  Future<void> write(String key, String value) => _storage.write(key, value);
}
