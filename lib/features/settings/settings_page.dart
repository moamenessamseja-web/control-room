import 'package:flutter/material.dart';

import '../../data/github/github_client.dart';
import '../../data/secure_token.dart';
import '../../domain/github/github_errors.dart';
import '../../ui/strings.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.tokenStore,
    required this.client,
  });

  final GitHubTokenStore tokenStore;
  final GitHubClient client;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _tokenController = TextEditingController();
  bool _hasSavedToken = false;
  bool _busy = false;
  bool _obscureToken = true;
  String? _status;
  bool _statusIsError = false;
  GitHubConnectionInfo? _connection;

  @override
  void initState() {
    super.initState();
    _loadTokenState();
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _loadTokenState() async {
    try {
      final token = await widget.tokenStore.readToken();
      if (!mounted) return;
      setState(() => _hasSavedToken = token != null);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = S.secureStorageUnavailable;
        _statusIsError = true;
      });
    }
  }

  Future<void> _saveToken() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _status = null;
      _connection = null;
    });
    try {
      await widget.tokenStore.saveToken(token);
      _tokenController.clear();
      if (!mounted) return;
      setState(() {
        _hasSavedToken = true;
        _status = S.tokenSaved;
        _statusIsError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = S.tokenSaveFailed;
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _testConnection() async {
    if (_busy || !_hasSavedToken) return;
    setState(() {
      _busy = true;
      _status = null;
      _connection = null;
    });
    try {
      final connection = await widget.client.testConnection();
      if (!mounted) return;
      setState(() {
        _connection = connection;
        _status = S.connectionSucceeded;
        _statusIsError = false;
      });
    } on GitHubApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = _messageFor(error);
        _statusIsError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = S.connectionFailed;
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _messageFor(GitHubApiException error) {
    if (error.statusCode == 401) return S.githubUnauthorized;
    if (error.statusCode == 403 && error.isRateLimit) return S.githubRateLimited;
    if (error.statusCode == 403) return S.githubForbidden;
    if (error.statusCode == 404) return S.githubNotFound;
    if (error.statusCode == 0) return S.githubNetworkError;
    return S.connectionFailed;
  }

  Future<void> _clearToken() async {
    if (_busy || !_hasSavedToken) return;
    setState(() => _busy = true);
    try {
      await widget.tokenStore.deleteToken();
      if (!mounted) return;
      setState(() {
        _hasSavedToken = false;
        _connection = null;
        _status = S.tokenDeleted;
        _statusIsError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = S.tokenDeleteFailed;
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 28),
      children: [
        Text(S.githubAccess, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(S.githubTokenExplanation, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 20),
        Text(S.githubTokenLabel, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        TextField(
          controller: _tokenController,
          enabled: !_busy,
          obscureText: _obscureToken,
          autocorrect: false,
          enableSuggestions: false,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            hintText: 'github_pat_…',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: _obscureToken ? S.showToken : S.hideToken,
              onPressed: () => setState(() => _obscureToken = !_obscureToken),
              icon: Icon(_obscureToken ? Icons.visibility : Icons.visibility_off),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _saveToken,
          icon: const Icon(Icons.lock_outline),
          label: Text(S.saveToken),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy || !_hasSavedToken ? null : _testConnection,
          icon: const Icon(Icons.link),
          label: Text(S.testConnection),
        ),
        if (_hasSavedToken) ...[
          const SizedBox(height: 8),
          Text(S.tokenStoredSecurely, style: Theme.of(context).textTheme.bodySmall),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _busy ? null : _clearToken,
              icon: const Icon(Icons.delete_outline),
              label: Text(S.deleteToken),
            ),
          ),
        ],
        if (_busy) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
        ],
        if (_status != null) ...[
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _statusIsError ? colors.errorContainer : colors.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _status!,
                style: TextStyle(
                  color: _statusIsError ? colors.onErrorContainer : colors.onSecondaryContainer,
                ),
              ),
            ),
          ),
        ],
        if (_connection != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.connectedAccount, style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 4),
                  SelectableText(_connection!.login, textDirection: TextDirection.ltr),
                  const SizedBox(height: 12),
                  Text(
                    S.rateLimitRemaining + ': ' +
                        (_connection!.rateLimit.remaining?.toString() ?? S.notAvailable),
                    textDirection: TextDirection.ltr,
                  ),
                  Text(
                    S.rateLimitLimit + ': ' +
                        (_connection!.rateLimit.limit?.toString() ?? S.notAvailable),
                    textDirection: TextDirection.ltr,
                  ),
                  if (_connection!.rateLimit.resetAt != null)
                    Text(
                      S.rateLimitReset + ': ' +
                          _connection!.rateLimit.resetAt!.toLocal().toString(),
                      textDirection: TextDirection.ltr,
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
