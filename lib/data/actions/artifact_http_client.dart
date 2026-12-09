import 'package:http/http.dart' as http;

/// The HTTP client used by the downloader. The implementation does not follow redirects: the
/// downloader has to read the redirect itself before it decides where to go.
abstract class ArtifactHttpClient {
  Future<ArtifactHttpResponse> get(Uri uri, {Map<String, String> headers = const {}});

  void close();
}

class ArtifactHttpResponse {
  const ArtifactHttpResponse({
    required this.statusCode,
    required this.headers,
    required this.bodyBytes,
    this.location,
  });

  final int statusCode;
  final Map<String, String> headers;
  final List<int> bodyBytes;
  final Uri? location;

  bool get isRedirect =>
      statusCode == 301 ||
      statusCode == 302 ||
      statusCode == 307 ||
      statusCode == 308;
}

/// The real client. `http.Client.send` does not follow redirects, which is what the
/// downloader needs: it must see the redirect and judge it.
class HttpArtifactHttpClient implements ArtifactHttpClient {
  HttpArtifactHttpClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<ArtifactHttpResponse> get(
    Uri uri, {
    Map<String, String> headers = const {},
  }) async {
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers.addAll(headers);
    final streamed = await _client.send(request);
    final response = await http.Response.fromStream(streamed);
    final location = response.headers['location'];
    return ArtifactHttpResponse(
      statusCode: response.statusCode,
      headers: response.headers,
      bodyBytes: response.bodyBytes,
      location: location == null ? null : Uri.tryParse(location),
    );
  }

  @override
  void close() => _client.close();
}
