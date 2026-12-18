import 'package:dio/dio.dart';

/// Retries GET requests that failed to reach the server (timeouts, dropped
/// connections), with a short backoff. Writes are never retried here, so a
/// purchase or call start is never sent twice by accident.
class RetryInterceptor extends Interceptor {
  RetryInterceptor(
    this._dio, {
    this.delays = const [Duration(milliseconds: 500), Duration(seconds: 1)],
  });

  final Dio _dio;
  final List<Duration> delays;
  static const _attempt = 'retryAttempt';

  static const Set<DioExceptionType> _retryable = {
    DioExceptionType.connectionError,
    DioExceptionType.connectionTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.sendTimeout,
  };

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    final attempt = (request.extra[_attempt] as int?) ?? 0;
    if (request.method != 'GET' ||
        !_retryable.contains(err.type) ||
        attempt >= delays.length) {
      return handler.next(err);
    }
    await Future<void>.delayed(delays[attempt]);
    request.extra[_attempt] = attempt + 1;
    try {
      handler.resolve(await _dio.fetch<dynamic>(request));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
