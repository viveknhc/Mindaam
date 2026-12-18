import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/core/realtime/realtime.dart';
import 'package:mindaam/features/calls/data/calls_repository.dart';
import 'package:mindaam/features/calls/media/call_media.dart';

enum CallRole { caller, host }

enum CallPhase {
  /// Caller: her phone is ringing.
  outgoing,

  /// Host: someone is calling.
  incoming,

  /// Accepted; joining the audio/video channel.
  connecting,
  live,
  ended,
}

/// Why a call that never went live stopped, or a live call's end reason.
enum CallOutcome {
  ended,
  declined,
  cancelled,
  missed,
  noCoins,
  connectionLost,
  failed,
}

CallOutcome outcomeForReason(String reason) => switch (reason) {
  'INSUFFICIENT_COINS' => CallOutcome.noCoins,
  'CONNECTION_LOST' || 'SERVER_ERROR' => CallOutcome.connectionLost,
  'HOST_DECLINED' => CallOutcome.declined,
  'CALLER_CANCELLED' => CallOutcome.cancelled,
  'RING_TIMEOUT' => CallOutcome.missed,
  _ => CallOutcome.ended,
};

/// The one call this device is in, from ringing to the summary screen.
@immutable
class ActiveCall {
  const ActiveCall({
    required this.role,
    required this.type,
    required this.peerName,
    required this.phase,
    this.callId = '',
    this.coinsPerMinute,
    this.coinBalance,
    this.liveSince,
    this.minutesBilled = 0,
    this.lowBalanceSecondsLeft,
    this.outcome,
    this.summary,
    this.error,
    this.muted = false,
    this.speakerOn = true,
    this.rated = false,
  });

  final CallRole role;
  final CallType type;
  final String peerName;
  final CallPhase phase;

  /// Empty until the server has created the call.
  final String callId;
  final int? coinsPerMinute;

  /// Caller only: coins left, updated every billed minute.
  final int? coinBalance;
  final DateTime? liveSince;
  final int minutesBilled;

  /// Caller only: set when coins run out within a minute.
  final int? lowBalanceSecondsLeft;
  final CallOutcome? outcome;
  final CallSummary? summary;

  /// A message for [CallOutcome.failed].
  final String? error;
  final bool muted;
  final bool speakerOn;
  final bool rated;

  bool get isCaller => role == CallRole.caller;
  bool get isOver => phase == CallPhase.ended;

  /// The call reached [CallPhase.live] at some point.
  bool get wasLive => liveSince != null;

  ActiveCall copyWith({
    CallPhase? phase,
    String? callId,
    int? coinsPerMinute,
    int? coinBalance,
    DateTime? liveSince,
    int? minutesBilled,
    int? lowBalanceSecondsLeft,
    CallOutcome? outcome,
    CallSummary? summary,
    String? error,
    bool? muted,
    bool? speakerOn,
    bool? rated,
  }) => ActiveCall(
    role: role,
    type: type,
    peerName: peerName,
    phase: phase ?? this.phase,
    callId: callId ?? this.callId,
    coinsPerMinute: coinsPerMinute ?? this.coinsPerMinute,
    coinBalance: coinBalance ?? this.coinBalance,
    liveSince: liveSince ?? this.liveSince,
    minutesBilled: minutesBilled ?? this.minutesBilled,
    lowBalanceSecondsLeft: lowBalanceSecondsLeft ?? this.lowBalanceSecondsLeft,
    outcome: outcome ?? this.outcome,
    summary: summary ?? this.summary,
    error: error ?? this.error,
    muted: muted ?? this.muted,
    speakerOn: speakerOn ?? this.speakerOn,
    rated: rated ?? this.rated,
  );
}

/// Runs this device's side of a call. The server decides everything that
/// costs money; this keeps the screen in step with its events and sends the
/// heartbeats that keep billing going.
class CallController extends Notifier<ActiveCall?> {
  static const heartbeatEvery = Duration(seconds: 5);

  /// Extra wait after the server's ring timeout before giving up locally.
  static const ringSlack = Duration(seconds: 5);

  CallsRepository get _repo => ref.read(callsRepositoryProvider);
  CallMedia get _media => ref.read(callMediaProvider);
  Realtime? _realtime;
  Timer? _ringTimer;
  Timer? _heartbeat;

  @override
  ActiveCall? build() {
    _realtime = ref.watch(realtimeProvider);
    final sub = _realtime?.events.listen(_onEvent);
    ref.onDispose(() {
      unawaited(sub?.cancel());
      _stopTimers();
    });
    return null;
  }

  bool _isCurrent(Map<String, dynamic> data) =>
      state != null && !state!.isOver && data['callId'] == state!.callId;

  void _onEvent(RealtimeEvent e) {
    final d = e.data;
    switch (e.type) {
      case 'call:incoming':
        if (state != null && !state!.isOver) return;
        state = ActiveCall(
          role: CallRole.host,
          type: CallType.fromApi(d['callType']),
          peerName: d['callerName'] as String? ?? '',
          phase: CallPhase.incoming,
          callId: d['callId'] as String,
        );
        _ringTimer?.cancel();
        _ringTimer = Timer(const Duration(seconds: 30) + ringSlack, () {
          if (state?.phase == CallPhase.incoming) _finish(CallOutcome.missed);
        });
      case 'call:accepted':
        if (_isCurrent(d) && state!.phase == CallPhase.outgoing) {
          unawaited(_goLive(JoinInfo.fromJson(d)));
        }
      case 'call:declined':
        if (_isCurrent(d)) _finish(CallOutcome.declined);
      case 'call:cancelled':
        if (_isCurrent(d)) _finish(CallOutcome.cancelled);
      case 'call:missed':
        if (_isCurrent(d)) _finish(CallOutcome.missed);
      case 'call:ended':
        if (_isCurrent(d)) {
          final summary = CallSummary.fromJson(d);
          _finish(outcomeForReason(summary.reason), summary: summary);
        }
      case 'call:charged':
        if (_isCurrent(d)) {
          state = state!.copyWith(
            minutesBilled: (d['minute'] as num?)?.toInt(),
            coinBalance: (d['coinBalance'] as num?)?.toInt(),
          );
        }
      case 'call:low-balance':
        if (_isCurrent(d)) {
          state = state!.copyWith(
            coinBalance: (d['coinBalance'] as num?)?.toInt(),
            lowBalanceSecondsLeft: (d['secondsLeft'] as num?)?.toInt(),
          );
        }
    }
  }

  /// Caller: rings [hostId]. Throws [ApiException] (e.g. HOST_BUSY,
  /// INSUFFICIENT_COINS) and stays idle if the server refuses.
  Future<void> startCall({
    required String hostId,
    required String hostName,
    required CallType type,
    required int coinBalance,
  }) async {
    if (state != null && !state!.isOver) return;
    state = ActiveCall(
      role: CallRole.caller,
      type: type,
      peerName: hostName,
      phase: CallPhase.outgoing,
      coinBalance: coinBalance,
    );
    try {
      final started = await _repo.start(hostId, type);
      if (state?.phase != CallPhase.outgoing) {
        // Cancelled while the request was in flight.
        unawaited(_repo.cancel(started.callId).catchError((Object _) {}));
        return;
      }
      state = state!.copyWith(
        callId: started.callId,
        coinsPerMinute: started.coinsPerMinute,
      );
      _ringTimer?.cancel();
      _ringTimer = Timer(
        Duration(seconds: started.ringTimeoutSeconds) + ringSlack,
        () {
          if (state?.phase == CallPhase.outgoing) {
            unawaited(_repo.cancel(state!.callId).catchError((Object _) {}));
            _finish(CallOutcome.missed);
          }
        },
      );
    } on Object {
      state = null;
      rethrow;
    }
  }

  /// Caller: stop ringing.
  Future<void> cancel() async {
    final call = state;
    if (call == null || call.phase != CallPhase.outgoing) return;
    _stopTimers();
    state = null;
    if (call.callId.isNotEmpty) {
      await _repo.cancel(call.callId).catchError((Object _) {});
    }
  }

  /// Host: pick up.
  Future<void> accept() async {
    final call = state;
    if (call == null || call.phase != CallPhase.incoming) return;
    _ringTimer?.cancel();
    state = call.copyWith(phase: CallPhase.connecting);
    try {
      await _goLive(await _repo.accept(call.callId));
    } on ApiException catch (e) {
      _finish(CallOutcome.failed, error: e.message);
    }
  }

  /// Host: turn the call down.
  Future<void> decline() async {
    final call = state;
    if (call == null || call.phase != CallPhase.incoming) return;
    _stopTimers();
    state = null;
    await _repo.decline(call.callId).catchError((Object _) {});
  }

  /// Either side, while connecting or live.
  Future<void> hangUp() async {
    final call = state;
    if (call == null || call.isOver) return;
    if (call.phase == CallPhase.outgoing) return cancel();
    if (call.phase == CallPhase.incoming) return decline();
    _stopTimers();
    CallSummary? summary;
    try {
      summary = await _repo.end(call.callId);
    } on ApiException {
      // The server ends it anyway once heartbeats stop.
    }
    // A `call:ended` event may have arrived first with the same summary.
    if (state?.isOver ?? true) return;
    _finish(CallOutcome.ended, summary: summary);
  }

  Future<void> _goLive(JoinInfo info) async {
    _ringTimer?.cancel();
    state = state!.copyWith(phase: CallPhase.connecting);
    try {
      await _media.join(info, video: state!.type == CallType.video);
    } on CallMediaException catch (e) {
      // No audio means no call: end it so nobody is billed for silence.
      try {
        await _repo.end(info.callId);
      } on ApiException {
        // The server ends it anyway once heartbeats stop.
      }
      if (state != null && !state!.isOver) {
        _finish(CallOutcome.failed, error: e.message);
      }
      return;
    }
    if (state == null || state!.isOver) return;
    state = state!.copyWith(phase: CallPhase.live, liveSince: DateTime.now());
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(heartbeatEvery, (_) => _beat());
    unawaited(_beat());
  }

  Future<void> _beat() async {
    final call = state;
    if (call == null || call.phase != CallPhase.live) return;
    final viaSocket = await _realtime?.send('call:heartbeat', {
      'callId': call.callId,
    });
    if (viaSocket != null) return;
    try {
      await _repo.heartbeat(call.callId);
    } on ApiException {
      // Offline for a moment; the server's grace period covers it.
    }
  }

  void _finish(
    CallOutcome outcome, {
    CallSummary? summary,
    String? error,
  }) {
    _stopTimers();
    unawaited(_media.leave());
    final call = state;
    if (call == null) return;
    state = call.copyWith(
      phase: CallPhase.ended,
      outcome: outcome,
      summary: summary,
      error: error,
    );
  }

  void _stopTimers() {
    _ringTimer?.cancel();
    _heartbeat?.cancel();
  }

  /// Leave the summary screen.
  void dismiss() {
    if (state?.isOver ?? false) state = null;
  }

  Future<void> rate(int stars) async {
    final call = state;
    if (call == null || !call.isOver || call.rated) return;
    await _repo.rate(call.callId, stars);
    if (state?.callId == call.callId) state = state!.copyWith(rated: true);
  }

  Future<void> toggleMute() async {
    final call = state;
    if (call == null) return;
    await _media.setMuted(muted: !call.muted);
    state = call.copyWith(muted: !call.muted);
  }

  Future<void> toggleSpeaker() async {
    final call = state;
    if (call == null) return;
    await _media.setSpeakerOn(on: !call.speakerOn);
    state = call.copyWith(speakerOn: !call.speakerOn);
  }

  Future<void> switchCamera() => _media.switchCamera();
}

final callControllerProvider = NotifierProvider<CallController, ActiveCall?>(
  CallController.new,
);
