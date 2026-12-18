import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/network/api_client.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/features/hosts/domain/host.dart';

/// Calls the host browsing endpoints (callers only).
class HostsRepository {
  HostsRepository(this._dio);
  final Dio _dio;

  static const pageSize = 20;

  /// Online, verified hosts: free ones first, then best rated.
  Future<HostPage> online({String? language, int? cursor}) =>
      guardApi(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          '/hosts/online',
          queryParameters: {
            'limit': pageSize,
            'language': ?language,
            'cursor': ?cursor,
          },
        );
        return HostPage.fromJson(res.data!);
      });

  /// One host's profile. Throws `NOT_FOUND` if she is blocked, unverified
  /// or gone.
  Future<Host> profile(String id) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/hosts/$id');
    return Host.fromJson(res.data!);
  });
}

final hostsRepositoryProvider = Provider<HostsRepository>(
  (ref) => HostsRepository(ref.watch(dioProvider)),
);
