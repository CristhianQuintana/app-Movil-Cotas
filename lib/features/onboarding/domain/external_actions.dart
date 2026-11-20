import 'package:url_launcher/url_launcher.dart';

/// Abstrae aperturas externas para pruebas sin dependencias de plataforma.
abstract class ExternalActions {
  Future<bool> openUri(Uri uri);
}

final class UrlLauncherActions implements ExternalActions {
  @override
  Future<bool> openUri(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

final class RecordingExternalActions implements ExternalActions {
  final opened = <Uri>[];

  @override
  Future<bool> openUri(Uri uri) async {
    opened.add(uri);
    return true;
  }
}
