import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/github/github_errors.dart';
import '../secure_token.dart';
import 'github_transport.dart';

/// Authenticated, read-only GitHub client. Requests are pinned to api.github.com.
class GitHubClient {
  GitHubClient({required GitHubTokenStore tokenStore, GitHubTransport? transport})
      : _tokenStore = tokenStore,
        _transport = transport ?? HttpGitHubTransport();

  static final Uri _graphqlUri = Uri.https('api.github.com', '/graphql');
  static const String _apiVersion = '2022-11-28';

  final GitHubTokenStore _tokenStore;
  final GitHubTransport _transport;

  Future<GitHubApiResult<Map<String, dynamic>>> queryGraphQL(
    String query, {
    Map<String, dynamic> variables = const {},
  }) async {
    final operation = query.replaceAll(RegExp(r'#.*'), '').trimLeft();
    if (RegExp(r'^(mutation|subscription)\\b', caseSensitive: false)
        .hasMatch(operation)) {
      throw ArgumentError.value(query, 'query', 'Only read-only GraphQL queries are allowed');
    }
    final result = await _request(
      method: 'POST',
      uri: _graphqlUri,
      body: {'query': query, 'variables': variables},
    );
    final payload = result.data;
    if (payload is! Map<String, dynamic>) {
      throw const GitHubApiException(
        statusCode: 502,
        message: 'GitHub returned an unexpected GraphQL response.',
      );
    }
    final errors = payload['errors'];
    if (errors is List && errors.isNotEmpty) {
      throw GitHubApiException(
        statusCode: 200,
        message: 'GitHub could not complete the GraphQL query.',
        rateLimitRemaining: result.rateLimit.remaining,
        rateLimitReset: result.rateLimit.resetAt,
      );
    }
    final data = payload['data'];
    if (data is! Map<String, dynamic>) {
      throw const GitHubApiException(
        statusCode: 502,
        message: 'GitHub returned no GraphQL data.',
      );
    }
    return GitHubApiResult(data: data, rateLimit: result.rateLimit);
  }

  /// Read-only REST request. A full URL or traversal path is rejected.
  Future<GitHubApiResult<dynamic>> getRest(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    final normalized = path.startsWith('/') ? path.substring(1) : path;
    if (normalized.isEmpty ||
        normalized.contains('://') ||
        normalized.split('/').contains('..') ||
        normalized.startsWith('//')) {
      throw ArgumentError.value(path, 'path', 'Expected a relative GitHub API path');
    }
    return _request(
      method: 'GET',
      uri: Uri.https('api.github.com', normalized, queryParameters),
    );
  }

  Future<GitHubConnectionInfo> testConnection() async {
    const query = r'''
      query ControlRoomViewer {
        viewer { login }
        rateLimit { limit remaining used resetAt }
      }
    ''';
    final response = await queryGraphQL(query);
    final viewer = response.data['viewer'];
    if (viewer is! Map<String, dynamic> ||
        viewer['login'] is! String ||
        (viewer['login'] as String).isEmpty) {
      throw const GitHubApiException(
        statusCode: 502,
        message: 'GitHub did not return an account name.',
      );
    }
    return GitHubConnectionInfo(
      login: viewer['login'] as String,
      rateLimit: _rateLimitFromGraphQL(response.data['rateLimit'], response.rateLimit),
    );
  }

  Future<GitHubApiResult<dynamic>> _request({
    required String method,
    required Uri uri,
    Object? body,
  }) async {
    final token = await _tokenStore.readToken();
    if (token == null || token.isEmpty) {
      throw const GitHubApiException(
        statusCode: 0,
        message: 'Add a GitHub token before connecting.',
      );
    }

    http.Response response;
    try {
      response = await _transport.send(
        method: method,
        uri: uri,
        headers: {
          'Accept': 'application/vnd.github+json',
          'Authorization': 'Bearer ' + token,
          'X-GitHub-Api-Version': _apiVersion,
          if (body != null) 'Content-Type': 'application/json',
        },
        body: body,
      );
    } catch (_) {
      throw const GitHubApiException(
        statusCode: 0,
        message: 'Could not reach GitHub. Check the connection and try again.',
      );
    }

    final rateLimit = _rateLimitFromHeaders(response.headers);
    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw const GitHubApiException(
          statusCode: 502,
          message: 'GitHub returned an unreadable response.',
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final lowerBody = response.body.toLowerCase();
      final isRateLimit = response.statusCode == 429 ||
          (response.statusCode == 403 &&
              (rateLimit.remaining == 0 ||
                  lowerBody.contains('rate limit') ||
                  response.headers.containsKey('retry-after')));
      throw GitHubApiException(
        statusCode: response.statusCode,
        message: _errorMessage(response.statusCode, rateLimit, isRateLimit),
        isRateLimit: isRateLimit,
        rateLimitRemaining: rateLimit.remaining,
        rateLimitReset: rateLimit.resetAt,
      );
    }
    return GitHubApiResult(data: decoded, rateLimit: rateLimit);
  }

  GitHubRateLimit _rateLimitFromHeaders(Map<String, String> headers) {
    int? number(String key) => int.tryParse(headers[key] ?? '');
    final reset = number('x-ratelimit-reset');
    return GitHubRateLimit(
      limit: number('x-ratelimit-limit'),
      remaining: number('x-ratelimit-remaining'),
      used: number('x-ratelimit-used'),
      resetAt: reset == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(reset * 1000, isUtc: true),
    );
  }

  GitHubRateLimit _rateLimitFromGraphQL(dynamic raw, GitHubRateLimit fallback) {
    if (raw is! Map<String, dynamic>) return fallback;
    DateTime? reset;
    if (raw['resetAt'] is String) {
      reset = DateTime.tryParse(raw['resetAt'] as String)?.toUtc();
    }
    return GitHubRateLimit(
      limit: _asInt(raw['limit']) ?? fallback.limit,
      remaining: _asInt(raw['remaining']) ?? fallback.remaining,
      used: _asInt(raw['used']) ?? fallback.used,
      resetAt: reset ?? fallback.resetAt,
    );
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  String _errorMessage(int status, GitHubRateLimit rateLimit, bool isRateLimit) {
    if (status == 401) return 'The GitHub token is invalid or expired.';
    if (status == 403 && isRateLimit) {
      return 'GitHub API rate limit reached. Try again after it resets.';
    }
    if (status == 403) return 'GitHub denied access. Check the token permissions.';
    if (status == 404) {
      return 'The GitHub resource is unavailable or the token cannot access it.';
    }
    if (status == 429) return 'GitHub is rate limiting requests. Try again later.';
    return 'GitHub request failed (HTTP ' + status.toString() + ').';
  }

  void close() => _transport.close();
}
