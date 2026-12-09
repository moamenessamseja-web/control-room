import 'package:url_launcher/url_launcher.dart';

import '../../domain/handoff/seat_launch.dart';

class UrlLauncherAdapter implements ExternalLinkLauncher {
  @override
  Future<bool> launch(Uri uri) => launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
}
