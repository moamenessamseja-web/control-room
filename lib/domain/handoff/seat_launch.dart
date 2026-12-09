enum SeatLaunchStatus { opened, noLink, failed }

class SeatLaunchResult {
  const SeatLaunchResult(this.status);

  final SeatLaunchStatus status;

  bool get opened => status == SeatLaunchStatus.opened;
}

abstract class ExternalLinkLauncher {
  Future<bool> launch(Uri uri);
}

/// Normalizes launch outcomes so the UI never treats a missing or failed target as success.
class SeatLaunchCoordinator {
  const SeatLaunchCoordinator(this._launcher);

  final ExternalLinkLauncher _launcher;

  Future<SeatLaunchResult> open(String rawUri) async {
    final value = rawUri.trim();
    if (value.isEmpty) return const SeatLaunchResult(SeatLaunchStatus.noLink);

    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme) {
      return const SeatLaunchResult(SeatLaunchStatus.failed);
    }

    try {
      final opened = await _launcher.launch(uri);
      return SeatLaunchResult(
        opened ? SeatLaunchStatus.opened : SeatLaunchStatus.failed,
      );
    } catch (_) {
      return const SeatLaunchResult(SeatLaunchStatus.failed);
    }
  }
}
