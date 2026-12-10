import 'package:flutter/material.dart';

import '../../data/notifications/notification_backend.dart';
import '../../data/sync/inbox_store.dart';
import '../../domain/handoff/seat_launch.dart';
import '../../domain/inbox/inbox_error.dart';
import '../../domain/inbox/inbox_item.dart';
import '../../domain/inbox/inbox_notification_text.dart';
import '../../data/settings.dart';
import '../../ui/strings.dart';
import 'inbox_controller.dart';
import 'inbox_repository.dart';

/// The inbox: what needs the owner right now.
///
/// Every item comes from a real source and can be opened. The screen also says plainly what
/// the app cannot know, so a missing update is never read as a fact about a seat.
class InboxPage extends StatefulWidget {
  const InboxPage({
    super.key,
    required this.settings,
    required this.repository,
    required this.store,
    required this.backend,
    required this.links,
  });

  final AppSettings settings;
  final InboxReader repository;
  final InboxStore store;
  final NotificationBackend backend;
  final ExternalLinkLauncher links;

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  late final InboxController _controller;
  String? _lastRepository;

  @override
  void initState() {
    super.initState();
    _controller = InboxController(
      repository: widget.repository,
      store: widget.store,
      backend: widget.backend,
      text: _notificationText(),
      notificationsEnabled: () => widget.settings.notificationsEnabled,
      repositoryName: () => widget.settings.repository,
    );
    _lastRepository = widget.settings.repository;
    widget.settings.addListener(_onSettingsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.refreshPermission();
      _controller.load();
    });
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onSettingsChanged);
    _controller.dispose();
    super.dispose();
  }

  /// A different repository means different items: the list is read again. The notification
  /// preference is part of the settings too, so the screen is rebuilt when it changes.
  void _onSettingsChanged() {
    if (widget.settings.repository != _lastRepository) {
      _lastRepository = widget.settings.repository;
      _controller.load(manual: true);
    }
    if (mounted) setState(() {});
  }

  /// The wording of a notification follows the language of the app.
  InboxNotificationText _notificationText() => InboxNotificationText(
        title: (item) => S.inboxNotificationTitle,
        body: (item) {
          switch (item.type) {
            case InboxItemType.ciFailure:
              return S.inboxNotifyCiFailure(item.title);
            case InboxItemType.ownerDecision:
              return S.inboxNotifyOwnerDecision(item.title);
            case InboxItemType.unassignedCard:
              return S.inboxNotifyUnassignedCard(item.title);
          }
        },
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final controller = _controller;
        return RefreshIndicator(
          onRefresh: () => controller.load(manual: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
            children: [
              _intro(context),
              _notificationCard(context, controller),
              _knowledgeCard(context),
              if (controller.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (controller.error != InboxErrorKind.none &&
                  controller.error != InboxErrorKind.noRepository)
                _errorCard(context, controller.error),
              if (controller.warning != null) _warningCard(context, controller),
              if (controller.error == InboxErrorKind.noRepository)
                _hintCard(context, S.inboxNoRepository),
              if (controller.snapshot != null &&
                  !controller.hasItems &&
                  controller.error == InboxErrorKind.none)
                _hintCard(context, S.inboxEmpty),
              if (controller.hasItems)
                for (final item in controller.snapshot!.items) _itemCard(context, item),
            ],
          ),
        );
      },
    );
  }

  Widget _intro(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(S.inboxIntro, style: theme.textTheme.bodyMedium),
    );
  }

  Widget _hintCard(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, style: theme.textTheme.bodyMedium),
      ),
    );
  }

  /// The app preference and the system permission are two different things, and both are shown.
  Widget _notificationCard(BuildContext context, InboxController controller) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: widget.settings.notificationsEnabled,
              onChanged: (value) => widget.settings.setNotificationsEnabled(value),
              title: Text(S.inboxNotificationsEnabled, style: theme.textTheme.bodyMedium),
            ),
            if (!widget.settings.notificationsEnabled)
              Text(S.inboxNotificationsDisabled, style: theme.textTheme.bodySmall),
            if (widget.settings.notificationsEnabled && !controller.permissionGranted)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.inboxPermissionMissing, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => controller.requestPermission(),
                      child: Text(S.inboxAllowNotifications),
                    ),
                  ],
                ),
              ),
            if (widget.settings.notificationsEnabled && controller.permissionGranted)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(S.inboxPermissionGranted, style: theme.textTheme.bodySmall),
              ),
            if (controller.notificationError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(S.inboxNotificationFailed, style: theme.textTheme.bodySmall),
              ),
            if (controller.baselineCreated)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(S.inboxBaselineCreated, style: theme.textTheme.bodySmall),
              ),
          ],
        ),
      ),
    );
  }

  /// The app says what it cannot know, so a missing update is never read as a fact.
  Widget _knowledgeCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.inboxKnowledgeTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Text(S.inboxKnowledgeBody, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _errorCard(BuildContext context, InboxErrorKind kind) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_errorText(kind), style: theme.textTheme.bodyMedium),
            if (kind == InboxErrorKind.forbidden) ...[
              const SizedBox(height: 6),
              Text(S.githubTokenExplanation, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  /// The cached copy is shown with an honest banner: the data is real but old.
  Widget _warningCard(BuildContext context, InboxController controller) {
    final theme = Theme.of(context);
    final snapshot = controller.snapshot;
    final stamp = snapshot == null ? '' : _date(snapshot.fetchedAt);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.inboxCachedWarning(stamp), style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(S.refreshFailedUsingCache, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(BuildContext context, InboxItem item) {
    final theme = Theme.of(context);
    final link = item.link;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _tag(context, _typeText(item.type)),
                _tag(context, _priorityText(item.priority)),
                _tag(
                  context,
                  item.isConfirmed
                      ? S.inboxConfidenceConfirmed
                      : S.inboxConfidenceInferred,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(item.title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final entry in item.facts.entries)
              _fact(context, _factLabel(entry.key), entry.value),
            if (item.occurredAt != null)
              _fact(context, S.updated, _date(item.occurredAt!)),
            if (link != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _openSource(context, link),
                icon: const Icon(Icons.open_in_new),
                label: Text(S.inboxOpenSource),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tag(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: theme.textTheme.labelSmall),
    );
  }

  Widget _fact(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(child: Text(label, style: theme.textTheme.bodySmall)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              style: theme.textTheme.bodySmall,
              textDirection: TextDirection.ltr,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openSource(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await widget.links.launch(uri);
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text(S.inboxOpenFailed)));
    }
  }

  String _typeText(InboxItemType type) {
    switch (type) {
      case InboxItemType.ciFailure:
        return S.inboxTypeCiFailure;
      case InboxItemType.ownerDecision:
        return S.inboxTypeOwnerDecision;
      case InboxItemType.unassignedCard:
        return S.inboxTypeUnassignedCard;
    }
  }

  String _priorityText(InboxPriority priority) {
    switch (priority) {
      case InboxPriority.critical:
        return S.inboxPriorityCritical;
      case InboxPriority.high:
        return S.inboxPriorityHigh;
      case InboxPriority.normal:
        return S.inboxPriorityNormal;
    }
  }

  String _factLabel(InboxFact fact) {
    switch (fact) {
      case InboxFact.branch:
        return S.inboxFactBranch;
      case InboxFact.pullRequest:
        return S.inboxFactPullRequest;
      case InboxFact.runNumber:
        return S.inboxFactRunNumber;
      case InboxFact.status:
        return S.inboxFactStatus;
      case InboxFact.cardState:
        return S.inboxFactCardState;
      case InboxFact.seat:
        return S.inboxFactSeat;
      case InboxFact.author:
        return S.inboxFactAuthor;
      case InboxFact.baseBranch:
        return S.inboxFactBaseBranch;
      case InboxFact.headBranch:
        return S.inboxFactHeadBranch;
      case InboxFact.workflow:
        return S.inboxFactWorkflow;
    }
  }

  String _errorText(InboxErrorKind kind) {
    switch (kind) {
      case InboxErrorKind.none:
        return '';
      case InboxErrorKind.noRepository:
        return S.inboxNoRepository;
      case InboxErrorKind.noToken:
        return S.inboxNoToken;
      case InboxErrorKind.unauthorized:
        return S.githubUnauthorized;
      case InboxErrorKind.forbidden:
        return S.githubForbidden;
      case InboxErrorKind.rateLimited:
        return S.githubRateLimited;
      case InboxErrorKind.notFound:
        return S.githubNotFound;
      case InboxErrorKind.network:
        return S.githubNetworkError;
      case InboxErrorKind.malformed:
        return S.ciBadResponse;
      case InboxErrorKind.unknown:
        return S.connectionFailed;
    }
  }

  /// Dates stay in Latin digits, the way the rest of the app writes them.
  String _date(DateTime value) {
    final local = value.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$minute';
  }
}
