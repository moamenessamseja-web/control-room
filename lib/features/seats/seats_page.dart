import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/github/github_client.dart';
import '../../data/prefs_storage.dart';
import '../../data/settings.dart';
import '../../domain/handoff/handoff_composer.dart';
import '../../domain/handoff/seat_launch.dart';
import '../../domain/handoff/task_card_uri.dart';
import '../../domain/ops/task_card.dart';
import '../../ui/strings.dart';
import '../tasks/task_repository.dart';
import 'seat_registry.dart';
import 'url_launcher_adapter.dart';

class SeatsPage extends StatefulWidget {
  const SeatsPage({
    super.key,
    required this.settings,
    required this.client,
    required this.cache,
  });

  final AppSettings settings;
  final GitHubClient client;
  final TaskCache cache;

  @override
  State<SeatsPage> createState() => _SeatsPageState();
}

class _SeatsPageState extends State<SeatsPage> {
  late final TextEditingController _repositoryController =
      TextEditingController(text: widget.settings.repository ?? '');
  late final TaskRepository _tasks =
      TaskRepository(client: widget.client, cache: widget.cache);
  late final UrlLauncherAdapter _urlLauncher = UrlLauncherAdapter();
  late final SeatLaunchCoordinator _seatLaunch =
      SeatLaunchCoordinator(_urlLauncher);

  SeatRegistry? _registry;
  TaskSnapshot? _snapshot;
  TaskCard? _selectedTask;
  String _nextSeat = '';
  String _defaultBranch = 'main';
  bool _loading = false;
  bool _registryLoading = true;
  bool _copied = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRegistry();
    if (widget.settings.repository != null) {
      _loadTasks(widget.settings.repository!);
    }
  }

  @override
  void dispose() {
    _repositoryController.dispose();
    super.dispose();
  }

  Future<void> _loadRegistry() async {
    try {
      final store = await PrefsStorage.open();
      if (store == null) {
        throw StateError(S.seatStorageUnavailable);
      }
      final registry = SeatRegistry(store);
      await registry.load();
      if (mounted) setState(() => _registry = registry);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _registryLoading = false);
    }
  }

  Future<void> _loadTasks(String repository) async {
    final name = repository.trim();
    if (!RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$').hasMatch(name)) {
      setState(() => _error = S.enterRepository);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _copied = false;
    });
    try {
      final repoResponse = await widget.client.getRest('/repos/$name');
      final repoData = repoResponse.data;
      if (repoData is! Map<String, dynamic> ||
          repoData['default_branch'] is! String) {
        throw const FormatException('GitHub did not return the default branch.');
      }
      final branch = repoData['default_branch'] as String;
      final snapshot = await _tasks.load(name, forceRefresh: true);
      await widget.settings.setRepository(name);
      if (!mounted) return;
      setState(() {
        _defaultBranch = branch;
        _snapshot = snapshot;
        _selectedTask = snapshot.cards.isEmpty ? null : snapshot.cards.first;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editSeat(SeatConfig seat) async {
    final label = TextEditingController(text: seat.label == seat.id ? '' : seat.label);
    final link = TextEditingController(text: seat.launchUri);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${S.editSeat}: ${seat.id}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: label,
              decoration: InputDecoration(labelText: S.seatLabel),
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: link,
              decoration: InputDecoration(
                labelText: S.seatLaunchUri,
                helperText: S.seatLaunchUriHelp,
              ),
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.save),
          ),
        ],
      ),
    );
    if (result == true && mounted) {
      try {
        await _registry!.configure(
          seatId: seat.id,
          label: label.text,
          launchUri: link.text,
        );
        if (mounted) {
          setState(() {});
          _message(S.seatSaved);
        }
      } catch (error) {
        if (mounted) _message(error.toString());
      }
    }
    label.dispose();
    link.dispose();
  }

  HandoffDraft? get _draft {
    final task = _selectedTask;
    if (task == null) return null;
    final resolution = task.resolveStatus(
      ledgerStatus: _snapshot?.ledger[task.id],
    );
    return const HandoffComposer().compose(
      task: task,
      nextSeat: _nextSeat,
      resolvedStatus: resolution.status,
      statusIsInferred: resolution.isInferred,
    );
  }

  SeatConfig? get _nextSeatConfig {
    final registry = _registry;
    if (registry == null || _nextSeat.isEmpty) return null;
    for (final seat in registry.seats) {
      if (seat.id == _nextSeat) return seat;
    }
    return null;
  }

  Future<void> _copyHandoff() async {
    final draft = _draft;
    if (draft == null || !draft.canCopy) return;
    await Clipboard.setData(ClipboardData(text: draft.text));
    if (mounted) {
      setState(() => _copied = true);
      _message(S.copied);
    }
  }

  Future<void> _copyDraftForManualHandoff() async {
    final draft = _draft;
    if (draft == null || !draft.canCopy) return;
    await Clipboard.setData(ClipboardData(text: draft.text));
    if (mounted) setState(() => _copied = true);
  }

  Future<void> _openSeat() async {
    await _copyDraftForManualHandoff();
    final seat = _nextSeatConfig;
    final result = await _seatLaunch.open(seat?.launchUri ?? '');
    if (result.status == SeatLaunchStatus.noLink) {
      await _copyDraftForManualHandoff();
      if (mounted) _message(S.noSeatLink);
      return;
    }
    if (result.status == SeatLaunchStatus.failed) {
      await _copyDraftForManualHandoff();
      if (mounted) _message(S.seatOpenFailed);
      return;
    }
    if (mounted) _message(S.seatOpened);
  }

  Future<void> _openTaskCard() async {
    final task = _selectedTask;
    final repository = _snapshot?.repository;
    if (task == null || repository == null) return;
    final path = task.id.replaceAll('/', '');
    final uri = taskCardUri(
      repository: repository,
      defaultBranch: _defaultBranch,
      taskId: path,
    );
    try {
      final opened = await _urlLauncher.launch(uri);
      if (!opened && mounted) _message(S.seatOpenFailed);
    } catch (_) {
      if (mounted) _message(S.seatOpenFailed);
    }
  }

  Future<void> _acknowledge() async {
    final task = _selectedTask;
    final registry = _registry;
    if (task == null || registry == null) return;
    try {
      await registry.acknowledge(task.id);
      if (mounted) {
        setState(() {});
        _message(S.handoffAcknowledged);
      }
    } catch (error) {
      if (mounted) _message(error.toString());
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    final registry = _registry;
    final snapshot = _snapshot;
    final draft = _draft;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(S.seatsIntro, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 16),
        Text(S.seatsRepository, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        TextField(
          controller: _repositoryController,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            hintText: 'owner/name',
          ),
          textDirection: TextDirection.ltr,
          autocorrect: false,
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _loading ? null : () => _loadTasks(_repositoryController.text),
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_outlined),
          label: Text(S.loadSeatTasks),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        if (snapshot != null) ...[
          const SizedBox(height: 16),
          Text(S.selectTask, style: Theme.of(context).textTheme.titleSmall),
          DropdownButton<TaskCard>(
            isExpanded: true,
            value: snapshot.cards.contains(_selectedTask) ? _selectedTask : null,
            hint: Text(S.selectTask),
            items: snapshot.cards
                .map((task) => DropdownMenuItem<TaskCard>(
                      value: task,
                      child: Text('${task.id} · ${task.title}', overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (task) => setState(() {
              _selectedTask = task;
              _nextSeat = '';
              _copied = false;
            }),
          ),
        ],
        const Divider(height: 32),
        Text(S.seats, style: Theme.of(context).textTheme.titleLarge),
        if (registry == null)
          _registryLoading
              ? const Center(child: CircularProgressIndicator())
              : Text(_error ?? S.seatStorageUnavailable)
        else
          for (final seat in registry.seats)
            Card(
              child: ListTile(
                leading: const Icon(Icons.event_seat_outlined),
                title: Text(seat.id),
                subtitle: Text(
                  seat.hasLaunchTarget ? '${seat.label} · ${seat.launchUri}' : seat.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                ),
                trailing: IconButton(
                  tooltip: S.editSeat,
                  onPressed: () => _editSeat(seat),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ),
            ),
        if (snapshot != null && snapshot.cards.isNotEmpty) ...[
          const Divider(height: 32),
          Text(S.handoffPreview, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(S.nextSeat, style: Theme.of(context).textTheme.titleSmall),
          DropdownButton<String>(
            isExpanded: true,
            value: _nextSeat.isEmpty ? null : _nextSeat,
            hint: Text(S.nextSeat),
            items: (registry?.seats ?? const <SeatConfig>[])
                .where((seat) => seat.id != _selectedTask?.seat)
                .map((seat) => DropdownMenuItem<String>(
                      value: seat.id,
                      child: Text('${seat.id} · ${seat.label}'),
                    ))
                .toList(),
            onChanged: (value) => setState(() {
              _nextSeat = value ?? '';
              _copied = false;
            }),
          ),
          if (draft != null && draft.warnings.isNotEmpty)
            for (final warning in draft.warnings)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber_outlined, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(warning)),
                  ],
                ),
              ),
          if (draft != null && draft.canCopy)
            SelectableText(
              draft.text,
              textDirection: Directionality.of(context),
            ),
          if (_selectedTask != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: draft?.canCopy == true ? _copyHandoff : null,
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(_copied ? S.copied : S.copyHandoff),
                ),
                OutlinedButton.icon(
                  onPressed: _nextSeat.isEmpty ? null : _openSeat,
                  icon: const Icon(Icons.open_in_new),
                  label: Text(S.openSeat),
                ),
                OutlinedButton.icon(
                  onPressed: _openTaskCard,
                  icon: const Icon(Icons.description_outlined),
                  label: Text(S.openTaskCard),
                ),
                FilledButton(
                  onPressed: registry?.isAcknowledged(_selectedTask!.id) == true
                      ? null
                      : _acknowledge,
                  child: Text(
                    registry?.isAcknowledged(_selectedTask!.id) == true
                        ? S.handoffAcknowledged
                        : S.acknowledgeHandoff,
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}
