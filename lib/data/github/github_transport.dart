import 'dart:convert';

import 'package:http/http.dart' as http;

abstract class GitHubTransport {
  Future<http.Response> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
  });

  void close();
}

class HttpGitHubTransport implements GitHubTransport {
  HttpGitHubTransport({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<http.Response> send({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
  }) async {
    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) request.body = body is String ? body : jsonEncode(body);
    return http.Response.fromStream(await _client.send(request));
  }

  @override
  void close() => _client.close();
}
