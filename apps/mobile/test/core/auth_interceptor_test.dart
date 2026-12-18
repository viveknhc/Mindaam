import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindaam/core/network/auth_interceptor.dart';
import 'package:mindaam/core/network/retry_interceptor.dart';
import 'package:mindaam/core/storage/token_storage.dart';
import 'package:mindaam/features/auth/data/token_pair.dart';

import '../helpers/fake_adapter.dart';

const _old = TokenPair(accessToken: 'old-access', refreshToken: 'old-refresh');
const _new = TokenPair(accessToken: 'new-access', refreshToken: 'new-refresh');

void main() {
  late FakeAdapter adapter;
  late MemoryTokenStorage storage;
  late Dio dio;
  late int expired;

  setUp(() {
    storage = MemoryTokenStorage(_old);
    expired = 0;
    adapter = FakeAdapter((r) => (status: 200, body: {'ok': true}));
    final plain = Dio()..httpClientAdapter = adapter;
    dio = Dio()..httpClientAdapter = adapter;
    dio.interceptors.add(
      AuthInterceptor(
        tokens: storage,
        plainDio: plain,
        onSessionExpired: () => expired++,
      ),
    );
  });

  test('adds the bearer token', () async {
    await dio.get<void>('/me');
    expect(
      adapter.requests.single.headers['Authorization'],
      'Bearer old-access',
    );
  });

  test('skips the token for public calls', () async {
    await dio.post<void>('/auth/x', options: Options(extra: {noAuth: true}));
    expect(adapter.requests.single.headers['Authorization'], isNull);
  });

  test('on 401 refreshes once, stores the new pair and replays', () async {
    adapter.handler = (r) {
      if (r.path == '/auth/refresh') {
        expect(r.data, {'refreshToken': 'old-refresh'});
        return (status: 200, body: _new.toJson());
      }
      final auth = r.headers['Authorization'];
      return auth == 'Bearer new-access'
          ? (status: 200, body: {'id': 'u1'})
          : (status: 401, body: apiError('TOKEN_EXPIRED'));
    };

    final res = await dio.get<Map<String, dynamic>>('/me');

    expect(res.data, {'id': 'u1'});
    expect(storage.tokens, _new);
    expect(adapter.requests.map((r) => r.path), [
      '/me',
      '/auth/refresh',
      '/me',
    ]);
    expect(expired, 0);
  });

  test('parallel 401s trigger a single refresh', () async {
    var refreshes = 0;
    adapter.handler = (r) {
      if (r.path == '/auth/refresh') {
        refreshes++;
        return (status: 200, body: _new.toJson());
      }
      return r.headers['Authorization'] == 'Bearer new-access'
          ? (status: 200, body: {'ok': true})
          : (status: 401, body: apiError('TOKEN_EXPIRED'));
    };

    await Future.wait([dio.get<void>('/a'), dio.get<void>('/b')]);

    expect(refreshes, 1);
  });

  test('a rejected refresh clears tokens and signals expiry', () async {
    adapter.handler = (r) => r.path == '/auth/refresh'
        ? (status: 401, body: apiError('UNAUTHENTICATED'))
        : (status: 401, body: apiError('TOKEN_EXPIRED'));

    await expectLater(dio.get<void>('/me'), throwsA(isA<DioException>()));

    expect(storage.tokens, isNull);
    expect(expired, 1);
  });

  test('a still-401 replay is not refreshed again', () async {
    var refreshes = 0;
    adapter.handler = (r) {
      if (r.path == '/auth/refresh') {
        refreshes++;
        return (status: 200, body: _new.toJson());
      }
      return (status: 401, body: apiError('UNAUTHENTICATED'));
    };

    await expectLater(dio.get<void>('/me'), throwsA(isA<DioException>()));
    expect(refreshes, 1);
  });

  group('RetryInterceptor', () {
    test('retries GETs that could not connect, never POSTs', () async {
      var calls = 0;
      final failing = _ThrowingAdapter(() => calls++);
      final d = Dio()..httpClientAdapter = failing;
      d.interceptors.add(RetryInterceptor(d, delays: const [Duration.zero]));

      await expectLater(d.get<void>('/x'), throwsA(isA<DioException>()));
      expect(calls, 2);

      calls = 0;
      await expectLater(d.post<void>('/x'), throwsA(isA<DioException>()));
      expect(calls, 1);
    });
  });
}

class _ThrowingAdapter implements HttpClientAdapter {
  _ThrowingAdapter(this.onCall);
  final void Function() onCall;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    onCall();
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'offline',
    );
  }

  @override
  void close({bool force = false}) {}
}
