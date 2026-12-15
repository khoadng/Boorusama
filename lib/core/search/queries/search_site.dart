/// HTTPS at the site root keeps the host-only identity used by old favorites.
/// Credentials, parameters and fragments never belong in a saved search.
String searchSiteOf(String url) {
  final text = url.trim();
  final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  if (uri == null || uri.host.isEmpty) return '';
  final scheme = uri.scheme == 'https' ? '' : '${uri.scheme}://';
  final host = uri.host.contains(':') ? '[${uri.host}]' : uri.host;
  final port = uri.hasPort ? ':${uri.port}' : '';
  final path = uri.normalizePath().path.replaceFirst(RegExp(r'/+$'), '');
  return '$scheme$host$port$path';
}
