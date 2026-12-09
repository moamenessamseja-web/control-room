import 'package:control_room/data/actions/artifact_http_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('returns the original redirect so the downloader can validate it', () async {
    var requestSeen = false;
    final client = MockClient((request) async {
      requestSeen = true;
      expect(request.followRedirects, isFalse);
      expect(request.headers['Authorization'], 'Bearer test-token');
      return http.Response(
        '',
        302,
        headers: const {
          'location': 'https://objects.githubusercontent.com/signed.zip',
        },
      );
    });
    final adapter = HttpArtifactHttpClient(client: client);

    final response = await adapter.get(
      Uri.https('api.github.com', '/repos/example/repo/actions/artifacts/1/zip'),
      headers: const {'Authorization': 'Bearer test-token'},
    );

    expect(requestSeen, isTrue);
    expect(response.statusCode, 302);
    expect(
      response.location,
      Uri.https('objects.githubusercontent.com', '/signed.zip'),
    );
    adapter.close();
  });
}
