import 'package:control_room/app.dart';
import 'package:control_room/data/settings.dart';
import 'package:control_room/data/storage.dart';
import 'package:control_room/domain/language.dart';
import 'package:control_room/ui/strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() => AppLanguage.code = 'ar');

  Future<AppSettings> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(MemoryStorage());
    await tester.pumpWidget(App(settings: settings));
    await tester.pumpAndSettle();
    return settings;
  }

  testWidgets('the drawer offers the seven destinations', (tester) async {
    await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDrawerDestination), findsNWidgets(7));
  });

  testWidgets('a drawer destination opens its page and closes the drawer', (tester) async {
    await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('المقاعد').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'المقاعد'), findsOneWidget);
    // Confirm the page through its own content; ancestor finders can
    // count the title and subtitle as duplicate matches for the same tile.
    expect(find.text(S.seatsIntro), findsOneWidget);
    expect(find.textContaining('المقاعد مجهولة الهوية'), findsOneWidget);
  });

  testWidgets('Tasks opens the real task screen from the drawer', (tester) async {
    await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('المهام').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'المهام'), findsOneWidget);
    expect(find.text('المستودع (المالك/الاسم)'), findsOneWidget);
  });

  testWidgets('the drawer opens the real inbox screen', (tester) async {
    await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationDrawer),
        matching: find.text('الصندوق'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'الصندوق'), findsOneWidget);
    // The inbox is the real screen now, not the placeholder of the task card.
    expect(find.text(S.inboxIntro), findsOneWidget);
    expect(find.text(S.inboxKnowledgeTitle), findsOneWidget);
    expect(find.text(S.inboxNoRepository), findsOneWidget);
  });

  testWidgets('the bottom bar moves between the three fast pages', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('البناء والتشغيل').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'البناء والتشغيل'), findsOneWidget);
    // The CI destination is the real screen now, not the placeholder of the task card.
    expect(find.text(S.ciIntro), findsOneWidget);
    expect(find.text(S.ciNoRepository), findsOneWidget);
    expect(find.textContaining('T-05'), findsNothing);
  });

  testWidgets('the drawer opens the real CI screen', (tester) async {
    await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationDrawer),
        matching: find.text('البناء والتشغيل'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'البناء والتشغيل'), findsOneWidget);
    expect(find.text(S.ciIntro), findsOneWidget);
    expect(find.text(S.ciNoRepository), findsOneWidget);
  });

  testWidgets('the drawer language toggle switches the whole app to English', (tester) async {
    final settings = await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('الإنجليزية'));
    await tester.pumpAndSettle();
    expect(settings.language, 'en');
    expect(find.widgetWithText(AppBar, 'Inbox'), findsOneWidget);
  });

  testWidgets('the drawer opens the real repositories screen', (tester) async {
    await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationDrawer),
        matching: find.text('المستودعات'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'المستودعات'), findsOneWidget);
    expect(find.text(S.reposIntro), findsOneWidget);
    expect(find.text(S.reposNoRepository), findsOneWidget);
  });

  testWidgets('the repositories screen follows Arabic RTL and English LTR', (tester) async {
    final settings = await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationDrawer),
        matching: find.text('المستودعات'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.text(S.reposIntro))),
      TextDirection.rtl,
    );

    await settings.setLanguage('en');
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.text(S.reposIntro))),
      TextDirection.ltr,
    );
  });

  testWidgets('the drawer opens the real activity screen', (tester) async {
    await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationDrawer),
        matching: find.text('النشاط'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'النشاط'), findsOneWidget);
    expect(find.text(S.activityIntro), findsOneWidget);
    expect(find.text(S.activityNoRepository), findsOneWidget);
  });

  testWidgets('settings destination opens the GitHub token screen', (tester) async {
    await pumpApp(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    expect(find.text('الوصول إلى GitHub'), findsOneWidget);
    expect(find.text('اختبر الاتصال'), findsOneWidget);
    expect(find.text('حفظ التوكن بأمان'), findsOneWidget);
  });
}
