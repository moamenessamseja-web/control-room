/// The state of the CI & Builds screen: which runs are shown, which run is open, what its jobs
/// and artifacts are, and what happened on the last attempt.
///
/// The controller is stateless about the network: it never polls. A list refresh happens when
/// the screen opens (at most once per 30 seconds, the window is remembered in the cache) and
/// when the owner asks for it by hand.
library;

import 'package:flutter/foundation.dart';

import '../../data/actions/actions_cache.dart';
import '../../data/actions/actions_models.dart';
import '../../data/actions/actions_repository.dart';
import '../../data/actions/artifact_downloader.dart';
import '../../domain/github/github_errors.dart';

/// The failures the screen can show. Each one has its own message in the strings table.
enum CiErrorKind {
  none,
  noRepository,
  noToken,
  unauthorized,
  forbidden,
  rateLimited,
  notFound,
  network,
  format,
  unknown;

  /// Maps a thrown error to the kind the screen shows. The token is never part of the message.
  static CiErrorKind of(Object error) {
    if (error is GitHubApiException) {
      if (error.statusCode == 0) {
        return error.message.startsWith('Add a GitHub token')
            ? CiErrorKind.noToken
            : CiErrorKind.network;
      }
      if (error.statusCode == 401) return CiErrorKind.unauthorized;
      if (error.statusCode == 403) {
        return error.isRateLimit ? CiErrorKind.rateLimited : CiErrorKind.forbidden;
      }
      if (error.statusCode == 404) return CiErrorKind.notFound;
      if (error.statusCode == 429) return CiErrorKind.rateLimited;
      return CiErrorKind.unknown;
    }
    if (error is FormatException) return CiErrorKind.format;
    return CiErrorKind.unknown;
  }
}

class CiController extends ChangeNotifier {
  CiController({
    required ActionsRepository repository,
    required ActionsCache cache,
    required ArtifactDownloader downloader,
    required String? Function() repositoryName,
    DateTime Function()? clock,
  })  : _repository = repository,
        _cache = cache,
        _downloader = downloader,
        _repositoryName = repositoryName,
        _now = clock ?? DateTime.now;

  /// The window in which the list is not fetched again automatically.
  static const Duration refreshWindow = Duration(seconds: 30);

  final ActionsRepository _repository;
  final ActionsCache _cache;
  final ArtifactDownloader _downloader;
  final String? Function() _repositoryName;
  final DateTime Function() _now;

  CiRunsSnapshot? _snapshot;
  CiErrorKind _error = CiErrorKind.none;
  String? _warning;
  bool _loading = false;
  WorkflowRun? _openRun;
  List<WorkflowJob> _jobs = const <WorkflowJob>[];
  List<RunArtifact> _artifacts = const <RunArtifact>[];
  bool _detailsLoading = false;
  CiErrorKind _detailsError = CiErrorKind.none;
  bool _downloading = false;
  ArtifactDownloadOutcome? _downloadOutcome;

  CiRunsSnapshot? get snapshot => _snapshot;
  CiErrorKind get error => _error;

  /// Set when the data shown is the cached copy because the network failed.
  String? get warning => _warning;

  bool get isLoading => _loading;
  WorkflowRun? get openRun => _openRun;
  List<WorkflowJob> get jobs => _jobs;
  List<RunArtifact> get artifacts => _artifacts;
  bool get isDetailsLoading => _detailsLoading;
  CiErrorKind get detailsError => _detailsError;
  bool get isDownloading => _downloading;
  ArtifactDownloadOutcome? get downloadOutcome => _downloadOutcome;

  bool get hasRuns => _snapshot != null && _snapshot!.runs.isNotEmpty;

  /// Loads the workflow runs. An automatic load is skipped when the list was fetched less than
  /// [refreshWindow] ago; a manual load always asks the network.
  Future<void> load({bool manual = false}) async {
    final name = _repositoryName();
    if (name == null || name.trim().isEmpty) {
      _error = CiErrorKind.noRepository;
      _snapshot = null;
      _warning = null;
      notifyListeners();
      return;
    }
    final repository = name.trim();
    if (!manual && await _withinRefreshWindow(repository)) {
      // A new page/controller instance may inherit a recent refresh timestamp but have no
      // in-memory snapshot. Hydrate it from the last successful cache instead of rendering blank.
      try {
        final cached = await _repository.loadRuns(repository);
        _snapshot = cached;
        _warning = cached.warning;
        _error = CiErrorKind.none;
      } catch (error) {
        _error = CiErrorKind.of(error);
        _warning = _snapshot == null ? null : 'refresh_failed';
      }
      notifyListeners();
      return;
    }
    _loading = true;
    _error = CiErrorKind.none;
    notifyListeners();
    try {
      final snapshot = await _repository.loadRuns(repository, forceRefresh: true);
      _snapshot = snapshot;
      _warning = snapshot.warning;
      await _cache.write(_refreshKey(repository), _now().toUtc().toIso8601String());
    } catch (error) {
      _error = CiErrorKind.of(error);
      _warning = _snapshot == null ? null : 'refresh_failed';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Opens a run: its jobs and its artifacts are read now, not on every rebuild.
  Future<void> selectRun(WorkflowRun run) async {
    if (_openRun?.id == run.id && !_detailsLoading) {
      return;
    }
    final name = _repositoryName();
    if (name == null || name.trim().isEmpty) {
      _error = CiErrorKind.noRepository;
      notifyListeners();
      return;
    }
    _openRun = run;
    _jobs = const <WorkflowJob>[];
    _artifacts = const <RunArtifact>[];
    _detailsError = CiErrorKind.none;
    _detailsLoading = true;
    notifyListeners();
    try {
      final repository = name.trim();
      final jobs = await _repository.loadJobs(repository, run.id);
      final artifacts = await _repository.loadArtifacts(repository, run.id);
      _jobs = jobs;
      _artifacts = artifacts;
    } catch (error) {
      _detailsError = CiErrorKind.of(error);
    } finally {
      _detailsLoading = false;
      notifyListeners();
    }
  }

  void closeRun() {
    _openRun = null;
    _jobs = const <WorkflowJob>[];
    _artifacts = const <RunArtifact>[];
    _detailsError = CiErrorKind.none;
    notifyListeners();
  }

  /// Downloads one artifact through the secure flow and keeps the honest result.
  Future<void> downloadArtifact(RunArtifact artifact) async {
    final name = _repositoryName();
    if (name == null || name.trim().isEmpty) {
      _error = CiErrorKind.noRepository;
      notifyListeners();
      return;
    }
    _downloading = true;
    _downloadOutcome = null;
    notifyListeners();
    try {
      _downloadOutcome = await _downloader.download(
        artifact,
        repository: name.trim(),
        runId: _openRun?.id,
      );
    } catch (error) {
      _downloadOutcome = ArtifactDownloadOutcome(
        success: false,
        failure: CiErrorKind.of(error).name,
      );
    } finally {
      _downloading = false;
      notifyListeners();
    }
  }

  Future<bool> shareDownloadedArtifact() async {
    final path = _downloadOutcome?.localPath;
    if (_downloadOutcome?.success != true || path == null) return false;
    return _downloader.shareDownloadedFile(path);
  }

  void clearDownloadOutcome() {
    _downloadOutcome = null;
    notifyListeners();
  }

  String _refreshKey(String repository) =>
      'control_room.ci.last_list_fetch.' + repository.toLowerCase();

  Future<bool> _withinRefreshWindow(String repository) async {
    final raw = await _cache.read(_refreshKey(repository));
    final last = DateTime.tryParse(raw ?? '');
    if (last == null) return false;
    final elapsed = _now().toUtc().difference(last.toUtc());
    return elapsed >= Duration.zero && elapsed < refreshWindow;
  }
}