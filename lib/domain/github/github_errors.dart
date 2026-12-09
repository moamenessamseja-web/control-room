class GitHubApiException implements Exception {
  const GitHubApiException({
    required this.statusCode,
    required this.message,
    this.isRateLimit = false,
    this.rateLimitRemaining,
    this.rateLimitReset,
  });

  final int statusCode;
  final String message;
  final bool isRateLimit;
  final int? rateLimitRemaining;
  final DateTime? rateLimitReset;

  @override
  String toString() => 'GitHubApiException(' + statusCode.toString() + '): ' + message;
}

class GitHubRateLimit {
  const GitHubRateLimit({this.limit, this.remaining, this.used, this.resetAt});

  final int? limit;
  final int? remaining;
  final int? used;
  final DateTime? resetAt;
}

class GitHubApiResult<T> {
  const GitHubApiResult({required this.data, required this.rateLimit});

  final T data;
  final GitHubRateLimit rateLimit;
}

class GitHubConnectionInfo {
  const GitHubConnectionInfo({required this.login, required this.rateLimit});

  final String login;
  final GitHubRateLimit rateLimit;
}
