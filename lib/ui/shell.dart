import 'package:flutter/material.dart';

import '../data/actions/actions_cache.dart';
import '../data/actions/actions_repository.dart';
import '../data/actions/artifact_downloader.dart';
import '../data/actions/artifact_http_client.dart';
import '../data/github/github_client.dart';
import '../data/notifications/lazy_notification_backend.dart';
import '../data/notifications/notification_backend.dart';
import '../data/notifications/plugin_notification_backend.dart';
import '../data/secure_token.dart';
import '../data/settings.dart';
import '../data/sync/inbox_store.dart';
import '../data/sync/pull_request_reader.dart';
import '../domain/handoff/seat_launch.dart';
import '../features/activity/activity_page.dart';
import '../features/ci/ci_page.dart';
import '../features/repos/repositories_page.dart';
import '../features/inbox/inbox_caches.dart';
import '../features/inbox/inbox_page.dart';
import '../features/inbox/inbox_repository.dart';
import '../features/seats/seats_page.dart';
import '../features/seats/url_launcher_adapter.dart';
import '../features/settings/settings_page.dart';
import '../features/tasks/task_repository.dart';
import '../features/tasks/tasks_page.dart';
import 'destinations.dart';
import 'pages/placeholder_page.dart';
import 'strings.dart';

/// The frame of the app: a drawer with the seven places, and a bottom bar for the three
/// that are used on every visit. Pages that arrive in later cards stay honest placeholders.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<AppDestination> _fast = [
    AppDestination.inbox,
    AppDestination.tasks,
    AppDestination.ci,
  ];

  final SecureTokenStore _tokenStore = SecureTokenStore();
  late final GitHubClient _githubClient = GitHubClient(tokenStore: _tokenStore);
  late final Future<TaskCache> _taskCache = PreferencesTaskCache.open();

  // The CI screen reuses the same token store and the same GitHub client: no second secret.
  late final ArtifactHttpClient _artifactHttp = HttpArtifactHttpClient();
  late final Future<ActionsCache> _actionsCache = PreferencesActionsCache.open();
  late final ArtifactDownloader _artifactDownloader = ArtifactDownloader(
    tokenStore: _tokenStore,
    http: _artifactHttp,
    files: DeviceFileStore(),
  );
  final ExternalLinkLauncher _links = UrlLauncherAdapter();

  // The inbox reuses the same token, the same client and the same storage as the rest of
  // the app: there is no second secret, no second store and no second source of truth here.
  late final InboxStore _inboxStore = StorageInboxStore(widget.settings.storage);
  late final InboxRepository _inboxRepository = InboxRepository(
    tasks: TaskRepository(
      client: _githubClient,
      cache: StorageTaskCache(widget.settings.storage),
    ),
    actions: ActionsRepository(
      client: _githubClient,
      cache: StorageActionsCache(widget.settings.storage),
    ),
    pullRequests: PullRequestReader(client: _githubClient),
    store: _inboxStore,
  );

  // The platform plugin is started only when a notification is really needed: an operating
  // system that never answers must not hold the screen.
  late final NotificationBackend _notifications =
      LazyNotificationBackend(_createNotificationBackend);

  AppDestination _current = AppDestination.inbox;

  /// The real notifications when the platform plugin starts. A plugin that fails to start must
  /// not stop the app, so the no-op backend is used instead.
  Future<NotificationBackend> _createNotificationBackend() async {
    try {
      return await PluginNotificationBackend.create();
    } catch (_) {
      return const NoopNotificationBackend();
    }
  }

  void _open(AppDestination destination, {bool fromDrawer = false}) {
    if (fromDrawer) {
      Navigator.of(context).pop();
    }
    if (destination == _current) return;
    setState(() => _current = destination);
  }

  @override
  void dispose() {
    _githubClient.close();
    _artifactHttp.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomIndex = _fast.indexOf(_current);
    return Scaffold(
      appBar: AppBar(title: Text(_current.label)),
      drawer: NavigationDrawer(
        selectedIndex: AppDestination.values.indexOf(_current),
        onDestinationSelected: (index) =>
            _open(AppDestination.values[index], fromDrawer: true),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 16, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.appName, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(S.drawerSubtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          for (final destination in AppDestination.values)
            NavigationDrawerDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: Text(destination.label),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(28, 8, 28, 8),
            child: Divider(height: 1),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 4, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.language, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: 'ar', label: Text(S.arabic)),
                    ButtonSegment(value: 'en', label: Text(S.english)),
                  ],
                  selected: {widget.settings.language},
                  onSelectionChanged: (selection) =>
                      widget.settings.setLanguage(selection.first),
                ),
              ],
            ),
          ),
        ],
      ),
      body: _current == AppDestination.inbox
          ? InboxPage(
              settings: widget.settings,
              repository: _inboxRepository,
              store: _inboxStore,
              backend: _notifications,
              links: _links,
            )
          : _current == AppDestination.settings
          ? SettingsPage(tokenStore: _tokenStore, client: _githubClient)
          : _current == AppDestination.tasks
              ? FutureBuilder<TaskCache>(
                  future: _taskCache,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return Center(child: Text(snapshot.error.toString()));
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    return TasksPage(settings: widget.settings, client: _githubClient, cache: snapshot.data!);
                  },
                )
              : _current == AppDestination.seats
                  ? FutureBuilder<TaskCache>(
                      future: _taskCache,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) return Center(child: Text(snapshot.error.toString()));
                        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                        return SeatsPage(settings: widget.settings, client: _githubClient, cache: snapshot.data!);
                      },
                    )
                  : _current == AppDestination.ci
                      ? FutureBuilder<ActionsCache>(
                          future: _actionsCache,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) return Center(child: Text(snapshot.error.toString()));
                            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                            return CiPage(
                              settings: widget.settings,
                              client: _githubClient,
                              cache: snapshot.data!,
                              downloader: _artifactDownloader,
                              links: _links,
                            );
                          },
                        )
                      : _current == AppDestination.repositories
                          ? RepositoriesPage(
                              settings: widget.settings,
                              client: _githubClient,
                              links: _links,
                            )
                          : _current == AppDestination.activity
                              ? ActivityPage(
                                  settings: widget.settings,
                                  client: _githubClient,
                                  links: _links,
                                )
                              : PlaceholderPage(destination: _current),
      bottomNavigationBar: bottomIndex < 0
          ? null
          : NavigationBar(
              selectedIndex: bottomIndex,
              onDestinationSelected: (index) => _open(_fast[index]),
              destinations: [
                for (final destination in _fast)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.selectedIcon),
                    label: destination.label,
                  ),
              ],
            ),
    );
  }
}
