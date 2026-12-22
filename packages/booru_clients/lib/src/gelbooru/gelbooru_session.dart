import 'package:coreutils/coreutils.dart';
import 'package:dio/dio.dart';
import 'package:html/parser.dart' as html;

import '../common/feature.dart';

/// A signed user cookie includes a suffix that is not part of the API user ID.
final class SignedCookieSession {
  const SignedCookieSession._(this._origin, this._user, this._token);

  final String _origin;
  final String _user;
  final String _token;

  String get userId => _user.split('.').first;

  // Store the cookie pair in the existing credential field, bound to its origin.
  static const _prefix = 'signed|';
  String get encoded => '$_prefix$_origin|$_user|$_token';

  String _header(SignedSessionConfig config) =>
      '${config.userCookie}=$_user; ${config.sessionCookie}=$_token';

  static SignedCookieSession? _parse(Uri uri, String? user, String? token) {
    if (uri.scheme != 'https' ||
        uri.host.isEmpty ||
        user == null ||
        !RegExp(r'^[1-9][0-9]*\.[a-zA-Z0-9_=-]+$').hasMatch(user) ||
        token == null ||
        !RegExp(r'^[a-zA-Z0-9_.=-]+$').hasMatch(token)) {
      return null;
    }
    return SignedCookieSession._(uri.origin, user, token);
  }

  static Future<SignedCookieSession?> verify(
    Dio dio,
    AuthConfig auth,
    Map<String, String> cookies,
  ) async {
    final config = auth.signedSession;
    final login = Uri.tryParse(auth.loginUrl ?? '');
    if (config == null || login == null) return null;
    final candidate = _parse(
      login,
      cookies[config.userCookie],
      cookies[config.sessionCookie],
    );
    if (candidate == null) return null;
    final account = login.resolve(config.accountPath);
    if (account.scheme != 'https' || account.origin != login.origin) {
      return null;
    }
    final response = await dio.get<String>(
      account.toString(),
      options: Options(
        headers: {'Cookie': candidate._header(config)},
        responseType: ResponseType.plain,
        followRedirects: false,
      ),
    );
    // Logged-out browsers can still have both cookies. Check the numeric ID
    // on the account page's link to the signed-in user's favorites.
    final page = html.parse(response.data);
    for (final link in page.querySelectorAll('a[href]')) {
      final params = Uri.tryParse(link.attributes['href']!)?.queryParameters;
      if (params?['page'] == 'favorites' &&
          params?['s'] == 'view' &&
          params?['id'] == candidate.userId) {
        return candidate;
      }
    }
    return null;
  }

  static String _restoreHeader(Uri endpoint, String userId, String encoded) {
    final parts = encoded.substring(_prefix.length).split('|');
    if (parts case [final origin, final user, final token]) {
      final session = _parse(endpoint, user, token);
      if (session != null &&
          session._origin == origin &&
          session.userId == userId) {
        final config = GelbooruV2Config.siteCapabilities(
          '$origin/',
        ).auth?.signedSession;
        if (config != null) return session._header(config);
      }
    }
    throw StateError('Invalid session for this account or site.');
  }
}

Options gelbooruActionOptions({
  required Uri endpoint,
  required String userId,
  required String passHash,
  ValidateStatus? validateStatus,
}) {
  final signed = passHash.startsWith(SignedCookieSession._prefix);
  final cookie = signed
      ? SignedCookieSession._restoreHeader(endpoint, userId, passHash)
      : 'user_id=$userId; pass_hash=$passHash';
  return Options(
    extra: stateChangingRequestExtra,
    validateStatus: validateStatus,
    headers: {'Cookie': cookie},
    followRedirects: signed ? false : null,
  );
}
