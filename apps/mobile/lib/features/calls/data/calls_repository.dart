import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/network/api_client.dart';
import 'package:mindaam/core/network/api_exception.dart';

enum CallType {
  video('VIDEO'),
  audio('AUDIO');

  const CallType(this.api);
  final String api;

  static CallType fromApi(Object? v) => v == 'AUDIO' ? audio : video;
}

/// Reply to `POST /calls`: the host's phone is ringing.
class StartedCall {
  const StartedCall({
    required this.callId,
    required this.coinsPerMinute,
    required this.ringTimeoutSeconds,
  });

  factory StartedCall.fromJson(Map<String, dynamic> j) => StartedCall(
    callId: j['callId'] as String,
    coinsPerMinute: (j['coinsPerMinute'] as num).toInt(),
    ringTimeoutSeconds: (j['ringTimeoutSeconds'] as num?)?.toInt() ?? 30,
  );

  final String callId;
  final int coinsPerMinute;
  final int ringTimeoutSeconds;
}

/// What the calling SDK needs to join the call's channel.
class JoinInfo {
  const JoinInfo({
    required this.callId,
    required this.channelName,
    required this.rtcToken,
    required this.appId,
  });

  factory JoinInfo.fromJson(Map<String, dynamic> j) => JoinInfo(
    callId: j['callId'] as String,
    channelName: j['channelName'] as String,
    rtcToken: j['rtcToken'] as String,
    appId: j['appId'] as String,
  );

  final String callId;
  final String channelName;
  final String rtcToken;
  final String appId;
}

/// How a call ended and what it cost (`EndSummary` / `call:ended`).
class CallSummary {
  const CallSummary({
    required this.reason,
    required this.billedMinutes,
    required this.coinsCharged,
    required this.hostEarningPaise,
  });

  factory CallSummary.fromJson(Map<String, dynamic> j) => CallSummary(
    reason: j['reason'] as String? ?? 'ENDED',
    billedMinutes: (j['billedMinutes'] as num?)?.toInt() ?? 0,
    coinsCharged: (j['coinsCharged'] as num?)?.toInt() ?? 0,
    hostEarningPaise: (j['hostEarningPaise'] as num?)?.toInt() ?? 0,
  );

  /// e.g. CALLER_HUNG_UP, HOST_HUNG_UP, INSUFFICIENT_COINS, CONNECTION_LOST.
  final String reason;
  final int billedMinutes;
  final int coinsCharged;
  final int hostEarningPaise;
}

/// Calls the `/calls` endpoints.
class CallsRepository {
  CallsRepository(this._dio);
  final Dio _dio;

  Future<StartedCall> start(String hostId, CallType type) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/calls',
      data: {'hostId': hostId, 'type': type.api},
    );
    return StartedCall.fromJson(res.data!);
  });

  Future<JoinInfo> accept(String callId) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>('/calls/$callId/accept');
    return JoinInfo.fromJson(res.data!);
  });

  Future<void> decline(String callId) =>
      guardApi(() => _dio.post<void>('/calls/$callId/decline'));

  Future<void> cancel(String callId) =>
      guardApi(() => _dio.post<void>('/calls/$callId/cancel'));

  /// Hangs up. Null if the call had already ended.
  Future<CallSummary?> end(String callId) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>('/calls/$callId/end');
    final data = res.data;
    if (data == null || data['ended'] == false) return null;
    return CallSummary.fromJson(data);
  });

  /// Keeps billing going; false once the server has ended the call.
  Future<bool> heartbeat(String callId) => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/calls/$callId/heartbeat',
    );
    return res.data?['ok'] == true;
  });

  Future<void> rate(String callId, int stars) => guardApi(
    () => _dio.post<void>('/calls/$callId/rating', data: {'stars': stars}),
  );
}

final callsRepositoryProvider = Provider<CallsRepository>(
  (ref) => CallsRepository(ref.watch(dioProvider)),
);
