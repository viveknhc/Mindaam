import 'dart:async';

import 'package:mindaam/core/realtime/realtime.dart';

/// A [Realtime] that tests push events into and that records what is sent.
class FakeRealtime implements Realtime {
  final _events = StreamController<RealtimeEvent>.broadcast(sync: true);
  final sent = <(String, Map<String, dynamic>)>[];

  /// What [send] replies; null means "no connection".
  Map<String, dynamic>? Function(String event)? reply;

  void push(String type, Map<String, dynamic> data) =>
      _events.add(RealtimeEvent(type, {'type': type, ...data}));

  @override
  Stream<RealtimeEvent> get events => _events.stream;

  @override
  Future<Map<String, dynamic>?> send(
    String event,
    Map<String, dynamic> data,
  ) async {
    sent.add((event, data));
    return reply?.call(event);
  }

  @override
  void dispose() {}
}
