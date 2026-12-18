import 'package:dio/dio.dart';
import 'package:mindaam/core/storage/token_storage.dart';
import 'package:mindaam/features/auth/data/token_pair.dart';

/// Set `Options(extra: {noAuth: true})` on requests that must not carry or
/// refresh a token (login, refresh, logout).
const noAuth = 'noAuth';
const _retried = 'authRetried';

/// Adds the access token to every request. On a 401 it refreshes the token
/// pair once (rotating the refresh token) and replays the request.
///
/// It is a [QueuedInterceptor], so when several requests fail together only
/// the first refreshes; the rest see the new token and just replay.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this.tokens,
    required Dio plainDio,
    required this.onSessionExpired,
  }) : _plain = plainDio;

  final TokenStorage tokens;

  /// A Dio without this interceptor, used to refresh and replay; going
  /// through this interceptor again from inside it would deadlock the queue.
  final Dio _plain;
  final void Function() onSessionExpired;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[noAuth] != true) {
      final stored = await tokens.read();
      if (stored != null) {
        options.headers['Authorization'] = 'Bearer ${stored.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        request.extra[noAuth] == true ||
        request.extra[_retried] == true) {
      return handler.next(err);
    }

    final current = await tokens.read();
    if (current == null) {
      onSessionExpired();
      return handler.next(err);
    }

    var fresh = current;
    final sentWith = request.headers['Authorization'];
    // If another request already refreshed while this one was in flight,
    // just replay with the new token.
    if (sentWith == 'Bearer ${current.accessToken}') {
      try {
        fresh = await _refresh(current.refreshToken);
        await tokens.write(fresh);
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status != null && status >= 400 && status < 500) {
          // Refresh token is expired, revoked or reused: sign out.
          await tokens.clear();
          onSessionExpired();
        }
        return handler.next(err);
      }
    }

    request
      ..headers['Authorization'] = 'Bearer ${fresh.accessToken}'
      ..extra[_retried] = true;
    try {
      handler.resolve(await _plain.fetch<dynamic>(request));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<TokenPair> _refresh(String refreshToken) async {
    final res = await _plain.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );
    return TokenPair.fromJson(res.data!);
  }
}
