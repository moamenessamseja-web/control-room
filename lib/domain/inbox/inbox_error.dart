/// The failures the inbox can show. Each one has its own message in the strings table.
library;

import '../github/github_errors.dart';

/// The error kinds of the inbox. A permission or rate-limit answer is never hidden behind the
/// cached copy; only a lost connection falls back to it.
enum InboxErrorKind {
  none,
  noRepository,
  noToken,
  unauthorized,
  forbidden,
  rateLimited,
  notFound,
  network,
  malformed,
  unknown;

  /// True when the failure is a lost connection: only then may the cached copy be shown.
  bool get isOffline => this == InboxErrorKind.network;

  /// Maps a thrown error to the kind the screen shows. The token is never part of the message.
  static InboxErrorKind of(Object error) {
    if (error is InboxApiError) return error.kind;
    if (error is GitHubApiException) {
      if (error.statusCode == 0) {
        return looksLikeMissingToken(error.message)
            ? InboxErrorKind.noToken
            : InboxErrorKind.network;
      }
      return fromStatus(error.statusCode, rateLimited: error.isRateLimit);
    }
    if (error is FormatException) return InboxErrorKind.malformed;
    return InboxErrorKind.unknown;
  }

  /// The GitHub client answers a missing token with the same status as a lost connection, so
  /// the text of the failure is what tells the two apart.
  static bool looksLikeMissingToken(String message) =>
      message.contains('Add a GitHub token');

  /// Maps an HTTP status code to the kind the screen shows.
  static InboxErrorKind fromStatus(int statusCode, {bool rateLimited = false}) {
    if (statusCode == 0) return InboxErrorKind.network;
    if (statusCode == 401) return InboxErrorKind.unauthorized;
    if (statusCode == 403) {
      return rateLimited ? InboxErrorKind.rateLimited : InboxErrorKind.forbidden;
    }
    if (statusCode == 404) return InboxErrorKind.notFound;
    if (statusCode == 429) return InboxErrorKind.rateLimited;
    return InboxErrorKind.unknown;
  }
}

/// An error the inbox knows how to show. It carries the kind and a short, safe message.
class InboxApiError implements Exception {
  const InboxApiError(this.kind, this.message);

  final InboxErrorKind kind;
  final String message;

  @override
  String toString() => 'InboxApiError(' + kind.name + '): ' + message;
}
