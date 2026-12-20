import 'dart:io';

/// The API root a test build talks to, as people send it: pasted, typed or
/// scanned. The temporary servers change often, so it isn't baked into the app.
abstract final class ServerAddress {
  /// Runs the app on its built-in demo data instead of a server.
  static const demo = 'fixtures';

  /// CacheStorage key of the saved address.
  static const storageKey = 'server_url';

  static const _apiPath = '/api/v1';

  /// [input] as `https://host/api/v1`, or null when it isn't an address.
  ///
  /// Accepts a bare host, a full URL (with or without `/api/v1`), a link to any
  /// page of the site, or a message with a link in it. Public hosts always get
  /// https; http stays for a computer on the same network.
  static String? normalize(String input) {
    var text = input.trim();
    final link = RegExp(r'https?://[^\s<>"]+', caseSensitive: false).firstMatch(text);
    // A link at the end of a sentence brings its full stop along.
    if (link != null) text = link.group(0)!.replaceFirst(RegExp(r'[.,;:!?)\]}،؛]+$'), '');
    if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
    if (!text.contains('://')) text = 'http://$text';

    final uri = Uri.tryParse(text);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) return null;
    if (uri.userInfo.isNotEmpty || !_isHost(uri.host)) return null;

    final scheme = uri.scheme == 'https' || !_isLocal(uri.host) ? 'https' : 'http';
    final port = uri.hasPort && uri.port != 80 && uri.port != 443 ? ':${uri.port}' : '';
    // Anything before /api/v1 is a sub-folder install; any other path is just a page.
    final api = uri.path.indexOf(RegExp(r'/api(/|$)'));
    final folder = api > 0 ? uri.path.substring(0, api) : '';
    return '$scheme://${uri.host}$port$folder$_apiPath';
  }

  /// What to show in a settings row: the host alone.
  static String host(String address) => Uri.tryParse(address)?.host ?? address;

  static bool _isHost(String host) =>
      host == 'localhost' ||
      RegExp(r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$', caseSensitive: false).hasMatch(host);

  static bool _isLocal(String host) =>
      host == 'localhost' ||
      host.endsWith('.local') ||
      host.endsWith('.test') ||
      InternetAddress.tryParse(host) != null;
}
