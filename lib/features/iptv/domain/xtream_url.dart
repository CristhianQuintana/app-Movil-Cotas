/// Normaliza la base del panel sin quitar puertos ni rutas válidas.
Uri? normalizeXtreamServer(String raw) {
  var text = raw.trim();
  if (text.isEmpty || text.length > 300) {
    return null;
  }
  if (!text.contains('://')) {
    text = 'http://$text';
  }
  final uri = Uri.tryParse(text);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
    return null;
  }
  if (uri.scheme != 'http' && uri.scheme != 'https') {
    return null;
  }
  if (uri.userInfo.isNotEmpty || uri.host.contains('@')) {
    return null;
  }
  final segments = <String>[];
  for (final segment in uri.pathSegments) {
    if (segment.isEmpty) {
      continue;
    }
    final lower = segment.toLowerCase();
    if (lower == 'player_api.php' || lower == 'get.php' || lower == 'xmltv.php') {
      break;
    }
    segments.add(segment);
  }
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    pathSegments: segments,
  );
}
