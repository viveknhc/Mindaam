import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/network/api_client.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/core/network/auth_interceptor.dart';
import 'package:mindaam/features/auth/data/token_pair.dart';

enum LoginMethod { phone, email }

/// Turns what the user typed into what the API expects:
/// a 10-digit Indian number becomes `+91XXXXXXXXXX`, email is lower-cased.
String normalizeDestination(LoginMethod method, String input) {
  final v = input.trim();
  return switch (method) {
    LoginMethod.phone => '+91${v.replaceAll(RegExp(r'[\s-]'), '')}',
    LoginMethod.email => v.toLowerCase(),
  };
}

final _phoneDigits = RegExp(r'^[6-9]\d{9}$');
final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

bool isValidLocalPhone(String input) =>
    _phoneDigits.hasMatch(input.trim().replaceAll(RegExp(r'[\s-]'), ''));

bool isValidEmail(String input) => _email.hasMatch(input.trim());

/// Calls the public `/auth/*` endpoints.
class AuthRepository {
  AuthRepository(this._dio);
  final Dio _dio;

  static final _public = Options(extra: {noAuth: true});

  /// Sends a one-time code. Returns how long the code stays valid.
  Future<Duration> requestCode(LoginMethod method, String destination) =>
      guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>(
          '/auth/${method.name}/request',
          data: {method.name: destination},
          options: _public,
        );
        final seconds = res.data?['expiresIn'];
        return Duration(seconds: seconds is int ? seconds : 300);
      });

  Future<TokenPair> verifyCode(
    LoginMethod method,
    String destination,
    String code,
  ) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/${method.name}/verify',
      data: {method.name: destination, 'code': code},
      options: _public,
    );
    return TokenPair.fromJson(res.data!);
  });

  Future<void> logout(String refreshToken) => guardApi(() async {
    await _dio.post<void>(
      '/auth/logout',
      data: {'refreshToken': refreshToken},
      options: _public,
    );
  });
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider)),
);
