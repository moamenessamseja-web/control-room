import 'dart:io';

import 'package:control_room/domain/language.dart';
import 'package:control_room/ui/strings.dart';
import 'package:flutter_test/flutter_test.dart';

final _arabicLetter = RegExp(r'[\u0600-\u06FF]');

void main() {
  test('every key has a non-empty Arabic and English text in the right script', () {
    for (final e in S.table.entries) {
      expect(e.value.length, equals(2));
      expect(_arabicLetter.hasMatch(e.value[0]), isTrue);
      expect(e.value[1].trim().isNotEmpty, isTrue);
      expect(_arabicLetter.hasMatch(e.value[1]), isFalse);
    }
  });

  test('the getters follow the active language', () {
    AppLanguage.code = 'en';
    expect(S.tasks, equals('Tasks'));
    AppLanguage.code = 'ar';
    expect(S.tasks, equals('المهام'));
  });

  test('the inbox notification texts keep their placeholder in both languages', () {
    const keys = <String>[
      'inboxNotifyCiFailure',
      'inboxNotifyOwnerDecision',
      'inboxNotifyUnassignedCard',
      'inboxCachedWarning',
      'inboxLastSync',
    ];
    for (final key in keys) {
      expect(S.table.containsKey(key), isTrue, reason: 'missing string: ' + key);
      final placeholder = key == 'inboxCachedWarning' || key == 'inboxLastSync'
          ? '{time}'
          : '{title}';
      expect(S.table[key]![0].contains(placeholder), isTrue,
          reason: 'Arabic placeholder missing in ' + key);
      expect(S.table[key]![1].contains(placeholder), isTrue,
          reason: 'English placeholder missing in ' + key);
    }
  });

  test('getter keys and table keys cover each other', () {
    final src = File('lib/ui/strings.dart').readAsStringSync();
    final keys = RegExp(r"_t\('([^']+)'\)")
        .allMatches(src)
        .map((m) => m.group(1)!)
        .toSet();
    expect(keys, isNotEmpty);
    for (final k in keys) {
      expect(S.table.containsKey(k), isTrue,
          reason: 'getter key missing from table: $k');
    }
    for (final k in S.table.keys) {
      expect(keys.contains(k), isTrue,
          reason: 'table key without a getter: $k');
    }
  });
}
