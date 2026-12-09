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

  testWidgets('the bottom bar moves between the three fast pages', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('البناء والتشغيل').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'البناء والتشغيل'), findsOneWidget);
    expect(find.textContaining('T-05'), findsOneWidget);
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
