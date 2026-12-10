import 'package:control_room/data/notifications/notification_backend.dart';
import 'package:control_room/data/settings.dart';
import 'package:control_room/data/storage.dart';
import 'package:control_room/data/sync/inbox_store.dart';
import 'package:control_room/domain/github/github_errors.dart';
import 'package:control_room/domain/handoff/seat_launch.dart';
import 'package:control_room/domain/inbox/inbox_item.dart';
import 'package:control_room/domain/language.dart';
import 'package:control_room/features/inbox/inbox_page.dart';
import 'package:control_room/features/inbox/inbox_repository.dart';
import 'package:control_room/ui/strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStore implements InboxStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

class _FakeBackend implements NotificationBackend {
  _FakeBackend({this.granted = true});

  bool granted;
  int permissionRequests = 0;

  @override
  Future<bool> permissionGranted() async => granted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    granted = true;
    return granted;
  }

  @override
  Future<void> showNow(int id, String title, String body) async {}
}

class _FakeLinks implements ExternalLinkLauncher {
  final List<Uri> launched = <Uri>[];

  @override
  Future<bool> launch(Uri uri) async {
    launched.add(uri);
    return true;
  }
}

class _FakeReader implements InboxReader {
  _FakeReader(this.snapshot);

  InboxSnapshot snapshot;
  Object? error;

  @override
  Future<InboxSnapshot> load(String repository, {bool forceRefresh = false}) async {
    if (error != null) throw error!;
    return snapshot;
  }
}

InboxItem _item({
  String id = 'ci:42',
  InboxItemType type = InboxItemType.ciFailure,
  String title = 'feat(T-06): the inbox',
}) {
  return InboxItem(
    id: id,
    type: type,
    title: title,
    source: 'Build APK',
    sourcePath: '/repos/owner/repo/actions/runs/42',
    priority: InboxPriority.critical,
    confidence: InboxConfidence.confirmed,
    link: Uri.parse('https://github.com/owner/repo/actions/runs/42'),
    occurredAt: DateTime.utc(2026, 12, 10, 9),
    facts: <InboxFact, String>{InboxFact.branch: 'agent/seatA/T-06'},
  );
}

InboxSnapshot _snapshot({
  List<InboxItem> items = const <InboxItem>[],
  bool isCached = false,
  String? warning,
}) {
  return InboxSnapshot(
    repository: 'owner/repo',
    items: items,
    fetchedAt: DateTime.utc(2026, 12, 10, 9),
    isCached: isCached,
    warning: warning,
  );
}

Future<AppSettings> _settings() async {
  final settings = AppSettings(MemoryStorage());
  await settings.load();
  await settings.setRepository('owner/repo');
  return settings;
}

Widget _app({
  required AppSettings settings,
  required InboxReader reader,
  required NotificationBackend backend,
  required ExternalLinkLauncher links,
  String language = 'ar',
}) {
  AppLanguage.code = language;
  return MaterialApp(
    locale: Locale(language),
    supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(
      body: InboxPage(
        settings: settings,
        repository: reader,
        store: _MemoryStore(),
        backend: backend,
        links: links,
      ),
    ),
  );
}

void main() {
  tearDown(() => AppLanguage.code = 'ar');

  testWidgets('the items are shown with their type and their source', (tester) async {
    final settings = await _settings();
    final reader = _FakeReader(_snapshot(items: <InboxItem>[_item()]));

    await tester.pumpWidget(_app(
      settings: settings,
      reader: reader,
      backend: _FakeBackend(),
      links: _FakeLinks(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('feat(T-06): the inbox'), findsOneWidget);
    expect(find.text(S.inboxTypeCiFailure), findsOneWidget);
    expect(find.text(S.inboxPriorityCritical), findsOneWidget);
    expect(find.text(S.inboxConfidenceConfirmed), findsOneWidget);
    expect(find.text(S.inboxFactBranch), findsOneWidget);
    expect(find.text('agent/seatA/T-06'), findsOneWidget);
    expect(find.text(S.inboxOpenSource), findsOneWidget);
  });

  testWidgets('an empty inbox says that nothing needs the owner', (tester) async {
    final settings = await _settings();
    final reader = _FakeReader(_snapshot());

    await tester.pumpWidget(_app(
      settings: settings,
      reader: reader,
      backend: _FakeBackend(),
      links: _FakeLinks(),
    ));
    await tester.pumpAndSettle();

    expect(find.text(S.inboxEmpty), findsOneWidget);
  });

  testWidgets('a permission failure is shown as an error', (tester) async {
    final settings = await _settings();
    final reader = _FakeReader(_snapshot());
    reader.error = const GitHubApiException(statusCode: 401, message: 'Bad credentials');

    await tester.pumpWidget(_app(
      settings: settings,
      reader: reader,
      backend: _FakeBackend(),
      links: _FakeLinks(),
    ));
    await tester.pumpAndSettle();

    expect(find.text(S.githubUnauthorized), findsOneWidget);
    expect(find.text(S.inboxEmpty), findsNothing);
  });

  testWidgets('the cached copy says when it was read the last time', (tester) async {
    final settings = await _settings();
    final reader = _FakeReader(
      _snapshot(items: <InboxItem>[_item()], isCached: true, warning: 'offline'),
    );

    await tester.pumpWidget(_app(
      settings: settings,
      reader: reader,
      backend: _FakeBackend(),
      links: _FakeLinks(),
    ));
    await tester.pumpAndSettle();

    expect(find.text(S.refreshFailedUsingCache), findsOneWidget);
    expect(find.textContaining('2026-12-10'), findsWidgets);
  });

  testWidgets('the app says what it cannot know', (tester) async {
    final settings = await _settings();
    final reader = _FakeReader(_snapshot());

    await tester.pumpWidget(_app(
      settings: settings,
      reader: reader,
      backend: _FakeBackend(),
      links: _FakeLinks(),
    ));
    await tester.pumpAndSettle();

    expect(find.text(S.inboxKnowledgeTitle), findsOneWidget);
    expect(find.text(S.inboxKnowledgeBody), findsOneWidget);
  });

  testWidgets('the notification permission is asked for only on a tap', (tester) async {
    final settings = await _settings();
    final backend = _FakeBackend(granted: false);
    final reader = _FakeReader(_snapshot());

    await tester.pumpWidget(_app(
      settings: settings,
      reader: reader,
      backend: backend,
      links: _FakeLinks(),
    ));
    await tester.pumpAndSettle();

    expect(find.text(S.inboxPermissionMissing), findsOneWidget);
    expect(backend.permissionRequests, isZero);

    await tester.tap(find.text(S.inboxAllowNotifications));
    await tester.pumpAndSettle();

    expect(backend.permissionRequests, equals(1));
    expect(find.text(S.inboxPermissionGranted), findsOneWidget);
  });

  testWidgets('the app preference turns the notifications off and on', (tester) async {
    final settings = await _settings();
    final reader = _FakeReader(_snapshot());

    await tester.pumpWidget(_app(
      settings: settings,
      reader: reader,
      backend: _FakeBackend(),
      links: _FakeLinks(),
    ));
    await tester.pumpAndSettle();

    expect(settings.notificationsEnabled, isTrue);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(settings.notificationsEnabled, isFalse);
    expect(find.text(S.inboxNotificationsDisabled), findsOneWidget);
  });

  testWidgets('the source of an item is opened when the owner asks', (tester) async {
    final settings = await _settings();
    final reader = _FakeReader(_snapshot(items: <InboxItem>[_item()]));
    final links = _FakeLinks();

    await tester.pumpWidget(_app(
      settings: settings,
      reader: reader,
      backend: _FakeBackend(),
      links: links,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.inboxOpenSource));
    await tester.pumpAndSettle();

    expect(links.launched, hasLength(1));
    expect(links.launched.first.toString(), 'https://github.com/owner/repo/actions/runs/42');
  });

  testWidgets('Arabic is right to left and English is left to right', (tester) async {
    final settings = await _settings();

    await tester.pumpWidget(_app(
      settings: settings,
      reader: _FakeReader(_snapshot(items: <InboxItem>[_item()])),
      backend: _FakeBackend(),
      links: _FakeLinks(),
      language: 'ar',
    ));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(InboxPage))),
      TextDirection.rtl,
    );

    await tester.pumpWidget(_app(
      settings: settings,
      reader: _FakeReader(_snapshot(items: <InboxItem>[_item()])),
      backend: _FakeBackend(),
      links: _FakeLinks(),
      language: 'en',
    ));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(InboxPage))),
      TextDirection.ltr,
    );
    expect(find.text(S.inboxTypeCiFailure), findsOneWidget);
  });
}
