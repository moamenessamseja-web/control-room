/// Downloads one Actions artifact safely.
///
/// The flow is deliberate: the archive is requested from GitHub with the token, the redirect is
/// inspected and validated before anything is fetched, the signed storage URL is requested
/// WITHOUT the Authorization header, and the bytes are written to a local file whose size is
/// verified before a success is reported.
library;

import 'dart:io';

import 'package:flutter/services.dart';

import '../secure_token.dart';
import 'actions_models.dart';
import 'artifact_http_client.dart';

/// Where the downloaded file is written. Injectable so the write can be verified in tests.
abstract class LocalFileStore {
  /// Writes [bytes] under [fileName] and returns the path of the written file.
  Future<String> save(String fileName, List<int> bytes);

  /// The size of the file at [path], or null when it is not there.
  Future<int?> lengthOf(String path);

  /// Opens the platform share sheet for a previously saved file.
  Future<bool> share(String path) async => false;
}

/// Writes into the app cache directory of the device.
class DeviceFileStore implements LocalFileStore {
  DeviceFileStore({Directory? directory}) : _directory = directory;

  final Directory? _directory;

  @override
  Future<String> save(String fileName, List<int> bytes) async {
    final directory = _directory ??
        Directory(
          await _channel.invokeMethod<String>('getCacheDirectory') ??
              Directory.systemTemp.path,
        );
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }
    final file = File(directory.path + Platform.pathSeparator + fileName);
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Future<int?> lengthOf(String path) async {
    final file = File(path);
    if (!file.existsSync()) return null;
    return file.lengthSync();
  }

  static const MethodChannel _channel = MethodChannel('control_room/artifact_files');

  @override
  Future<bool> share(String path) async {
    try {
      return await _channel.invokeMethod<bool>(
            'shareArtifact',
            <String, Object>{'path': path},
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

/// The outcome of one download attempt. A success is only reported after the file was written
/// and verified; everything else carries a reason and the official GitHub link.
class ArtifactDownloadOutcome {
  const ArtifactDownloadOutcome({
    required this.success,
    this.localPath,
    this.byteCount,
    this.failure,
    this.manualUrl,
    this.expired = false,
  });

  final bool success;
  final String? localPath;
  final int? byteCount;

  /// A short machine readable reason: expired, unsafe_redirect, write_failed, ...
  final String? failure;

  /// The official GitHub page, so the owner can always fall back to a manual download.
  final Uri? manualUrl;

  final bool expired;
}

class ArtifactDownloader {
  ArtifactDownloader({
    required GitHubTokenStore tokenStore,
    required ArtifactHttpClient http,
    required LocalFileStore files,
  })  : _tokenStore = tokenStore,
        _http = http,
        _files = files;

  /// The hosts GitHub redirects an artifact download to. Anything else is refused.
  static const Set<String> allowedStorageHosts = {
    'objects.githubusercontent.com',
    'release-assets.githubusercontent.com',
    'github-releases.githubusercontent.com',
    'pipelines.actions.githubusercontent.com',
  };

  /// The Azure storage host GitHub used for artifact redirects.
  static const String _azureStorageSuffix = '.blob.core.windows.net';

  final GitHubTokenStore _tokenStore;
  final ArtifactHttpClient _http;
  final LocalFileStore _files;

  Future<ArtifactDownloadOutcome> download(
    RunArtifact artifact, {
    required String repository,
    int? runId,
  }) async {
    final manualUrl = _manualUrl(repository, runId);
    if (artifact.expired) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'expired',
        manualUrl: manualUrl,
        expired: true,
      );
    }
    final archive = artifact.archiveDownloadUrl;
    final expectedArchivePath =
        '/repos/' + repository + '/actions/artifacts/' + artifact.id.toString() + '/zip';
    if (archive == null ||
        archive.scheme != 'https' ||
        archive.host != 'api.github.com' ||
        archive.userInfo.isNotEmpty ||
        archive.port != 443 ||
        archive.path != expectedArchivePath) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'invalid_url',
        manualUrl: manualUrl,
      );
    }
    final token = await _tokenStore.readToken();
    if (token == null || token.isEmpty) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'no_token',
        manualUrl: manualUrl,
      );
    }

    ArtifactHttpResponse response;
    try {
      response = await _http.get(
        archive,
        headers: {
          'Accept': 'application/vnd.github+json',
          'Authorization': 'Bearer ' + token,
          'X-GitHub-Api-Version': '2022-11-28',
        },
      );
    } catch (_) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'network',
        manualUrl: manualUrl,
      );
    }

    List<int> bytes;
    if (response.isRedirect) {
      final target = response.location;
      if (!_isAllowedStorageHost(target)) {
        return ArtifactDownloadOutcome(
          success: false,
          failure: 'unsafe_redirect',
          manualUrl: manualUrl,
        );
      }
      ArtifactHttpResponse signed;
      try {
        // The signed URL carries its own temporary token. The GitHub Authorization header is
        // never sent to the storage host.
        signed = await _http.get(
          target!,
          headers: const {'Accept': 'application/octet-stream'},
        );
      } catch (_) {
        return ArtifactDownloadOutcome(
          success: false,
          failure: 'network',
          manualUrl: manualUrl,
        );
      }
      if (signed.statusCode < 200 || signed.statusCode >= 300) {
        return ArtifactDownloadOutcome(
          success: false,
          failure: _failureForStatus(signed.statusCode),
          manualUrl: manualUrl,
        );
      }
      bytes = signed.bodyBytes;
    } else if (response.statusCode >= 200 && response.statusCode < 300) {
      bytes = response.bodyBytes;
    } else {
      return ArtifactDownloadOutcome(
        success: false,
        failure: _failureForStatus(response.statusCode),
        manualUrl: manualUrl,
      );
    }

    if (bytes.isEmpty) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'empty_file',
        manualUrl: manualUrl,
      );
    }
    if (!_looksLikeZip(bytes)) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'invalid_archive',
        manualUrl: manualUrl,
      );
    }
    if (artifact.sizeInBytes > 0 && bytes.length != artifact.sizeInBytes) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'size_mismatch',
        manualUrl: manualUrl,
      );
    }

    final fileName = _safeFileName(artifact.name) + '-' + artifact.id.toString() + '.zip';
    String path;
    try {
      path = await _files.save(fileName, bytes);
    } catch (_) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'write_failed',
        manualUrl: manualUrl,
      );
    }
    int? written;
    try {
      written = await _files.lengthOf(path);
    } catch (_) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'write_failed',
        manualUrl: manualUrl,
      );
    }
    if (written == null || written != bytes.length) {
      return ArtifactDownloadOutcome(
        success: false,
        failure: 'write_failed',
        manualUrl: manualUrl,
      );
    }
    return ArtifactDownloadOutcome(
      success: true,
      localPath: path,
      byteCount: written,
      manualUrl: manualUrl,
    );
  }

  bool _looksLikeZip(List<int> bytes) {
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4b) return false;
    return (bytes[2] == 0x03 && bytes[3] == 0x04) ||
        (bytes[2] == 0x05 && bytes[3] == 0x06) ||
        (bytes[2] == 0x07 && bytes[3] == 0x08);
  }

  /// Opens the system share sheet for a successfully downloaded artifact.
  Future<bool> shareDownloadedFile(String path) => _files.share(path);

  /// Only an https URL on a known GitHub storage host is followed.
  bool _isAllowedStorageHost(Uri? target) {
    if (target == null) return false;
    if (target.scheme != 'https') return false;
    if (target.userInfo.isNotEmpty || target.port != 443) return false;
    final host = target.host.toLowerCase();
    if (allowedStorageHosts.contains(host)) return true;
    return host.endsWith(_azureStorageSuffix);
  }

  String _failureForStatus(int status) {
    if (status == 401) return 'unauthorized';
    if (status == 403) return 'forbidden';
    if (status == 404) return 'not_found';
    if (status == 429) return 'rate_limited';
    return 'http_error';
  }

  Uri _manualUrl(String repository, int? runId) {
    final path = runId == null
        ? '/' + repository + '/actions'
        : '/' + repository + '/actions/runs/' + runId.toString();
    return Uri.https('github.com', path);
  }

  String _safeFileName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_').trim();
    if (cleaned.isEmpty) return 'artifact';
    return cleaned.length > 80 ? cleaned.substring(0, 80) : cleaned;
  }
}