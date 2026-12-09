import 'package:flutter/material.dart';

import '../../data/github/github_client.dart';
import '../../data/settings.dart';
import '../../domain/ops/task_card.dart';
import '../../ui/strings.dart';
import 'task_repository.dart';

class TasksPage extends StatefulWidget {
  const TasksPage({
    super.key,
    required this.settings,
    required this.client,
    required this.cache,
  });

  final AppSettings settings;
  final GitHubClient client;
  final TaskCache cache;

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  late final TextEditingController _repositoryController =
      TextEditingController(text: widget.settings.repository ?? '');
  late final TaskRepository _repository =
      TaskRepository(client: widget.client, cache: widget.cache);

  TaskSnapshot? _snapshot;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.settings.repository != null) _load(forceRefresh: true);
  }

  @override
  void dispose() {
    _repositoryController.dispose();
    super.dispose();
  }

  Future<void> _load({required bool forceRefresh}) async {
    final name = _repositoryController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = S.enterRepository);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.settings.setRepository(name);
      final result = await _repository.load(name, forceRefresh: forceRefresh);
      if (mounted) setState(() => _snapshot = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Set<String> _doneIds(TaskSnapshot snapshot) => snapshot.cards
      .where((card) => card.resolveStatus(
            ledgerStatus: snapshot.ledger[card.id],
          ).status == TaskStatus.done)
      .map((card) => card.id)
      .toSet();

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    return RefreshIndicator(
      onRefresh: () => _load(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(S.tasksIntro, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 12),
          TextField(
            controller: _repositoryController,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: S.repositoryOwnerName,
              hintText: 'owner/repository',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: S.loadTasks,
                onPressed: _loading ? null : () => _load(forceRefresh: true),
                icon: const Icon(Icons.sync),
              ),
            ),
            onSubmitted: (_) => _load(forceRefresh: true),
          ),
          const SizedBox(height: 8),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (snapshot != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(snapshot.repository, textDirection: TextDirection.ltr),
                ),
                Chip(
                  label: Text(snapshot.isCached ? S.cached : S.live),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            if (snapshot.warning != null)
              Text(S.refreshFailedUsingCache,
                  style: Theme.of(context).textTheme.bodySmall),
            Text(S.tasksCount(snapshot.cards.length),
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 12),
            for (final status in TaskStatus.values)
              if (snapshot.cards.any((card) =>
                  card.resolveStatus(
                    ledgerStatus: snapshot.ledger[card.id],
                    doneTaskIds: _doneIds(snapshot),
                  ).status == status)) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 4,
                    top: 12,
                    bottom: 4,
                  ),
                  child: Text(_statusLabel(status),
                      style: Theme.of(context).textTheme.titleSmall),
                ),
                for (final card in snapshot.cards.where((card) =>
                    card.resolveStatus(
                      ledgerStatus: snapshot.ledger[card.id],
                      doneTaskIds: _doneIds(snapshot),
                    ).status == status))
                  _TaskTile(
                    card: card,
                    resolution: card.resolveStatus(
                      ledgerStatus: snapshot.ledger[card.id],
                      doneTaskIds: _doneIds(snapshot),
                    ),
                    onTap: () => _showDetails(card, snapshot),
                  ),
              ],
          ] else if (!_loading && _error == null)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(child: Text(S.noTasksLoaded)),
            ),
        ],
      ),
    );
  }

  String _statusLabel(TaskStatus status) {
    switch (status) {
      case TaskStatus.ready: return S.statusReady;
      case TaskStatus.inProgress: return S.statusInProgress;
      case TaskStatus.waiting: return S.statusWaiting;
      case TaskStatus.blocked: return S.statusBlocked;
      case TaskStatus.done: return S.statusDone;
      case TaskStatus.needsReview: return S.statusNeedsReview;
      case TaskStatus.unknown: return S.statusUnknown;
    }
  }

  void _showDetails(TaskCard card, TaskSnapshot snapshot) {
    final resolution = card.resolveStatus(ledgerStatus: snapshot.ledger[card.id]);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(card.id + ' · ' + card.title,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(_statusLabel(resolution.status)),
              if (resolution.isInferred) Chip(label: Text(S.inferred)),
              const Divider(height: 24),
              _detail(S.phase, card.phase),
              _detail(S.seat, card.seat),
              _detail(S.dependencies, card.dependsOn.join(', ')),
              _detail(S.lane, card.lane.join('\n')),
              _detail(S.frozenPaths, card.frozen.join('\n')),
              _detail(S.pullRequest, card.pr),
              _detail(S.commit, card.headSha),
              _detail(S.ciEvidence, card.ci),
              _detail(S.evidence, card.evidence),
              _detail(S.resumeHint, card.resumeHint),
              _detail(S.updated, card.updated),
              _detail(S.taskDescription, card.body),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 3),
            SelectableText(value.isEmpty ? '—' : value,
                textDirection: Directionality.of(context)),
          ],
        ),
      );
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.card,
    required this.resolution,
    required this.onTap,
  });

  final TaskCard card;
  final TaskStatusResolution resolution;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(card.title),
        subtitle: Text(card.id + (card.seat.isEmpty ? '' : ' · ' + card.seat)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(resolution.status.wireValue),
            if (resolution.isInferred)
              Text(S.inferred, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
