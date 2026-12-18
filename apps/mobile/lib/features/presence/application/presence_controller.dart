import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/network/api_client.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/core/realtime/realtime.dart';

/// Calls the `/presence` endpoints (verified hosts only).
class PresenceRepository {
  PresenceRepository(this._dio);
  final Dio _dio;

  Future<void> goOnline() =>
      guardApi(() => _dio.post<void>('/presence/online'));

  Future<void> goOffline() =>
      guardApi(() => _dio.post<void>('/presence/offline'));

  /// Keeps her listed; false if she is no longer online.
  Future<bool> heartbeat() => guardApi(() async {
    final res = await _dio.post<Map<String, dynamic>>('/presence/heartbeat');
    return res.data?['online'] == true;
  });
}

final presenceRepositoryProvider = Provider<PresenceRepository>(
  (ref) => PresenceRepository(ref.watch(dioProvider)),
);

/// Whether this host is online. While she is, a heartbeat keeps her in the
/// list; the server drops her about a minute after the last one.
class PresenceController extends Notifier<bool> {
  static const heartbeatEvery = Duration(seconds: 20);

  PresenceRepository get _repo => ref.read(presenceRepositoryProvider);
  Realtime? _realtime;
  Timer? _timer;

  @override
  bool build() {
    _realtime = ref.watch(realtimeProvider);
    ref.onDispose(() => _timer?.cancel());
    // She may still be online from a moment ago (e.g. after a reload).
    unawaited(_beat());
    return false;
  }

  Future<void> setOnline({required bool online}) async {
    if (online) {
      await _repo.goOnline();
      state = true;
      _startTimer();
    } else {
      _timer?.cancel();
      state = false;
      await _repo.goOffline();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(heartbeatEvery, (_) => unawaited(_beat()));
  }

  Future<void> _beat() async {
    bool online;
    final reply = await _realtime?.send('presence:heartbeat', const {});
    if (reply != null) {
      online = reply['online'] == true;
    } else {
      try {
        online = await _repo.heartbeat();
      } on ApiException {
        return; // Offline for a moment; try again next beat.
      }
    }
    if (online && !state) _startTimer();
    if (!online) _timer?.cancel();
    state = online;
  }
}

final presenceControllerProvider = NotifierProvider<PresenceController, bool>(
  PresenceController.new,
);
