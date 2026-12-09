import 'package:control_room/app.dart';
import 'package:control_room/data/settings.dart';
import 'package:control_room/data/storage.dart';
import 'package:control_room/domain/language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppLanguage.code = 'ar');

  testWidgets('starts in Arabic, right-to-left', (tester) async {
    await tester.pumpWidget(App(settings: AppSettings(MemoryStorage())));
    await tester.pumpAndSettle();
    expect(find.text('الصندوق'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.byType(Scaffold).first)),
      TextDirection.rtl,
    );
  });

  testWidgets('English flips the text and the direction', (tester) async {
    final settings = AppSettings(MemoryStorage());
    await tester.pumpWidget(App(settings: settings));
    await tester.pumpAndSettle();
    await settings.setLanguage('en');
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.byType(Scaffold).first)),
      TextDirection.ltr,
    );
  });
}
