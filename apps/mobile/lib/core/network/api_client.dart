import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/config/app_config.dart';
import 'package:mindaam/core/network/auth_interceptor.dart';
import 'package:mindaam/core/network/retry_interceptor.dart';
import 'package:mindaam/core/storage/token_storage.dart';

/// Fired when the refresh token stops working, so the app returns to login.
class SessionExpiredSignal {
  final _controller = StreamController<void>.broadcast();
  Stream<void> get stream => _controller.stream;
  void fire() => _controller.add(null);
  Future<void> dispose() => _controller.close();
}

final sessionExpiredProvider = Provider<SessionExpiredSignal>((ref) {
  final signal = SessionExpiredSignal();
  ref.onDispose(signal.dispose);
  return signal;
});

BaseOptions _baseOptions(AppConfig config) => BaseOptions(
  baseUrl: config.apiBaseUrl,
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 20),
  sendTimeout: const Duration(seconds: 20),
  contentType: Headers.jsonContentType,
);

/// The Dio every repository uses.
final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final plain = Dio(_baseOptions(config));
  final dio = Dio(_baseOptions(config));
  dio.interceptors.addAll([
    RetryInterceptor(dio),
    AuthInterceptor(
      tokens: ref.watch(tokenStorageProvider),
      plainDio: plain,
      onSessionExpired: ref.read(sessionExpiredProvider).fire,
    ),
  ]);
  ref.onDispose(() {
    dio.close();
    plain.close();
  });
  return dio;
});
