import 'package:flutter/material.dart';

import '../../data/github/github_client.dart';
import '../../data/settings.dart';
import '../../domain/github/github_errors.dart';
import '../../domain/handoff/seat_launch.dart';
import '../../ui/strings.dart';
import '../tasks/task_repository.dart';
import 'activity_models.dart';
import 'activity_repository.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({
    super.key,
    required this.settings,
    required this.client,
    required this.links,
  });

  final AppSettings settings;
  final GitHubClient client;
  final ExternalLinkLauncher links;

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  late final TextEditingController _repositoryController =
      TextEditingController(text: widget.settings.repository ?? '');
  late final ActivityRepository _repository = ActivityRepository(
    client: widget.client,
    tasks: TaskRepository(
      client: widget.client,
      cache: StorageTaskCache(widget.settings.storage),
    ),
  );

  ActivitySnapshot? _snapshot;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.settings.repository != null) {
      _load(widget.settings.repository!, persist: false);
    }
  }

  @override
  void dispose() {
    _repositoryController.dispose();
    super.dispose();
  }

  Future<void> _load(String repository, {bool persist = true}) async {
    final name = repository.trim();
    if (!RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+
    setState(() {
      _loading = true;
      _error = null;
      _snapshot = null;
    });
    try {
      if (persist) await widget.settings.setRepository(name);
      final result = await _repository.load(name);
      if (mounted) setState(() => _snapshot = result);
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorText(Object error) {
    if (error is GitHubApiException) {
      if (error.statusCode == 0) {
        return error.message.startsWith('Add a GitHub token')
            ? S.inboxNoToken
            : S.githubNetworkError;
      }
      if (error.statusCode == 401) return S.githubUnauthorized;
      if (error.statusCode == 403) {
        return error.isRateLimit ? S.githubRateLimited : S.githubForbidden;
      }
      if (error.statusCode == 404) return S.githubNotFound;
      if (error.statusCode == 429) return S.githubRateLimited;
      if (error.statusCode == 200) return S.reposBadResponse;
    }
    if (error is FormatException) return S.reposBadResponse;
    return S.reposUnknownError;
  }

  Future<void> _open(Uri uri) async {
    try {
      final opened = await widget.links.launch(uri);
      if (!opened && mounted) _showMessage(S.githubNetworkError);
    } catch (_) {
      if (mounted) _showMessage(S.githubNetworkError);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _eventTile(ActivityEvent event) {
    final isFailure = event.kind == ActivityEventKind.seatFailure;
    final subtitle = <String>[
      if (event.status.isNotEmpty) '${S.activityStatus}: ${event.status}',
      if (event.seat.isNotEmpty) '${S.activitySeat}: ${event.seat}',
      if (event.dateLabel.isNotEmpty) '${S.activityDate}: ${event.dateLabel}',
      if (event.result.isNotEmpty) '${S.activityResult}: ${event.result}',
    ].join('\n');
    return Card(
      child: ListTile(
        leading: Icon(
          isFailure ? Icons.warning_amber_outlined : Icons.history,
        ),
        title: Text(
          event.taskId.isEmpty ? event.title : '${event.taskId} · ${event.title}',
        ),
        subtitle: Text(subtitle.isEmpty ? S.notAvailable : subtitle),
        isThreeLine: subtitle.contains('\n'),
        trailing: IconButton(
          tooltip: S.activityOpenSource,
          onPressed: () => _open(event.sourceUrl),
          icon: const Icon(Icons.open_in_new),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    final failures = snapshot?.events
        .where((event) => event.kind == ActivityEventKind.seatFailure)
        .toList(growable: false);
    return RefreshIndicator(
      onRefresh: () => _load(_repositoryController.text, persist: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(S.activityIntro, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _repositoryController,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: S.repositoryOwnerName,
              hintText: 'owner/repository',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: S.activityLoad,
                onPressed: _loading ? null : () => _load(_repositoryController.text),
                icon: const Icon(Icons.sync),
              ),
            ),
            onSubmitted: (value) => _load(value),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (snapshot == null && !_loading && _error == null)
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: Text(S.activityNoRepository),
            ),
          if (snapshot != null) ...[
            const SizedBox(height: 16),
            Text(
              '${snapshot.repository} · ${snapshot.defaultBranch}',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(
              '${S.updated}: ${snapshot.fetchedAt.toLocal().toIso8601String()}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Divider(height: 28),
            Text(S.activityLedger, style: Theme.of(context).textTheme.titleLarge),
            if (snapshot.events
                .where((event) => event.kind == ActivityEventKind.ledgerTask)
                .isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.activityNoEvents),
              ),
            for (final event in snapshot.events)
              if (event.kind == ActivityEventKind.ledgerTask) _eventTile(event),
            const Divider(height: 28),
            Text(S.activitySeatFailures, style: Theme.of(context).textTheme.titleLarge),
            if (!snapshot.seatFailureLogFound)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.activityFailureLogMissing),
              )
            else if (failures!.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.activityNoFailures),
              ),
            if (snapshot.seatFailureLogFound)
              for (final event in failures!) _eventTile(event),
          ],
        ],
      ),
    );
  }
}
).hasMatch(name)) {
      setState(() {
        _error = S.enterRepository;
        _snapshot = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _snapshot = null;
    });
    try {
      if (persist) await widget.settings.setRepository(name);
      final result = await _repository.load(name);
      if (mounted) setState(() => _snapshot = result);
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorText(Object error) {
    if (error is GitHubApiException) {
      if (error.statusCode == 0) {
        return error.message.startsWith('Add a GitHub token')
            ? S.inboxNoToken
            : S.githubNetworkError;
      }
      if (error.statusCode == 401) return S.githubUnauthorized;
      if (error.statusCode == 403) {
        return error.isRateLimit ? S.githubRateLimited : S.githubForbidden;
      }
      if (error.statusCode == 404) return S.githubNotFound;
      if (error.statusCode == 429) return S.githubRateLimited;
      if (error.statusCode == 200) return S.reposBadResponse;
    }
    if (error is FormatException) return S.reposBadResponse;
    return S.reposUnknownError;
  }

  Future<void> _open(Uri uri) async {
    try {
      final opened = await widget.links.launch(uri);
      if (!opened && mounted) _showMessage(S.githubNetworkError);
    } catch (_) {
      if (mounted) _showMessage(S.githubNetworkError);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _eventTile(ActivityEvent event) {
    final isFailure = event.kind == ActivityEventKind.seatFailure;
    final subtitle = <String>[
      if (event.seat.isNotEmpty) '${S.activitySeat}: ${event.seat}',
      if (event.dateLabel.isNotEmpty) '${S.activityDate}: ${event.dateLabel}',
      if (event.result.isNotEmpty) '${S.activityResult}: ${event.result}',
    ].join('\n');
    return Card(
      child: ListTile(
        leading: Icon(
          isFailure ? Icons.warning_amber_outlined : Icons.history,
        ),
        title: Text(
          event.taskId.isEmpty ? event.title : '${event.taskId} · ${event.title}',
        ),
        subtitle: Text(subtitle.isEmpty ? S.notAvailable : subtitle),
        isThreeLine: subtitle.contains('\n'),
        trailing: IconButton(
          tooltip: S.activityOpenSource,
          onPressed: () => _open(event.sourceUrl),
          icon: const Icon(Icons.open_in_new),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    final failures = snapshot?.events
        .where((event) => event.kind == ActivityEventKind.seatFailure)
        .toList(growable: false);
    return RefreshIndicator(
      onRefresh: () => _load(_repositoryController.text, persist: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(S.activityIntro, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _repositoryController,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: S.repositoryOwnerName,
              hintText: 'owner/repository',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: S.activityLoad,
                onPressed: _loading ? null : () => _load(_repositoryController.text),
                icon: const Icon(Icons.sync),
              ),
            ),
            onSubmitted: (value) => _load(value),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (snapshot == null && !_loading && _error == null)
            Padding(
              padding: const EdgeInsets.only(top: 28),
              child: Text(S.activityNoRepository),
            ),
          if (snapshot != null) ...[
            const SizedBox(height: 16),
            Text(
              '${snapshot.repository} · ${snapshot.defaultBranch}',
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(
              '${S.updated}: ${snapshot.fetchedAt.toLocal().toIso8601String()}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Divider(height: 28),
            Text(S.activityLedger, style: Theme.of(context).textTheme.titleLarge),
            if (snapshot.events
                .where((event) => event.kind == ActivityEventKind.ledgerTask)
                .isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.activityNoEvents),
              ),
            for (final event in snapshot.events)
              if (event.kind == ActivityEventKind.ledgerTask) _eventTile(event),
            const Divider(height: 28),
            Text(S.activitySeatFailures, style: Theme.of(context).textTheme.titleLarge),
            if (!snapshot.seatFailureLogFound)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.activityFailureLogMissing),
              )
            else if (failures!.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(S.activityNoFailures),
              ),
            if (snapshot.seatFailureLogFound)
              for (final event in failures!) _eventTile(event),
          ],
        ],
      ),
    );
  }
}
