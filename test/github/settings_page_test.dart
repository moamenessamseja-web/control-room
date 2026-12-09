import 'dart:convert';

import 'package:control_room/data/github/github_client.dart';
import 'package:control_room/data/github/github_transport.dart';
import 'package:control_room/data/secure_token.dart';
import 'package:control_room/features/settings/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _MemoryTokenStore implements GitHubTokenStore {
  String? value;

  @override
  Future<String?> readToken() async => value;

  @override
  Future<void> saveToken(String token) async {
    value = token;
  }

  @override
  Future<void> deleteToken() async {
    value = null;
  }
}

class _ReplyTransport implements GitHubTransport {
  _ReplyTransport(this.status, this.body);

  final int status;
  final String body;

  @override
  Future<http.Response> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
  }) async =>
      http.Response(this.body, status);

  @override
  void close() {}
}

void main() {
  testWidgets('saves the token securely, tests the viewer and displays rate limit',
      (tester) async {
    final store = _MemoryTokenStore();
    final client = GitHubClient(
      tokenStore: store,
      transport: _ReplyTransport(
        200,
        jsonEncode({
          'data': {
            'viewer': {'login': 'control-room-owner'},
            'rateLimit': {'limit': 5000, 'remaining': 4990, 'used': 10},
          },
        }),
      ),
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SettingsPage(tokenStore: store, client: client)),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'github_pat_example_secret');
    await tester.tap(find.text('حفظ التوكن بأمان'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(store.value, 'github_pat_example_secret');
    expect(find.text('github_pat_example_secret'), findsNothing);
    expect(find.text('يوجد توكن محفوظ في التخزين الآمن على هذا الجهاز.'), findsOneWidget);

    await tester.tap(find.text('اختبر الاتصال'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('control-room-owner'), findsOneWidget);
    expect(find.textContaining('4990'), findsOneWidget);
    expect(find.text('تم الاتصال بنجاح بحساب GitHub.'), findsOneWidget);
    client.close();
  });

  testWidgets('shows a clear unauthorized message without exposing response details',
      (tester) async {
    final store = _MemoryTokenStore()..value = 'stored-secret';
    final client = GitHubClient(
      tokenStore: store,
      transport: _ReplyTransport(401, '{"message":"Bad credentials"}'),
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SettingsPage(tokenStore: store, client: client)),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختبر الاتصال'));
    await tester.pumpAndSettle();

    expect(find.text('التوكن غير صحيح أو انتهت صلاحيته (401).'), findsOneWidget);
    expect(find.textContaining('Bad credentials'), findsNothing);
    expect(find.textContaining('stored-secret'), findsNothing);
    client.close();
  });
}
