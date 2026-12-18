import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/config/app_config.dart';
import 'package:mindaam/core/storage/token_storage.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/profile/data/me_repository.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

/// One server push, e.g. `call:incoming` (see
/// services/api/src/realtime/realtime.service.ts for every type).
class RealtimeEvent {
  const RealtimeEvent(this.type, this.data);
  final String type;
  final Map<String, dynamic> data;

  @override
  String toString() => 'RealtimeEvent($type, $data)';
}

/// The live connection to the API for the signed-in user.
abstract class Realtime {
  Stream<RealtimeEvent> get events;

  /// Sends [event] and waits for the server's reply; null if there is no
  /// connection or no reply in time.
  Future<Map<String, dynamic>?> send(String event, Map<String, dynamic> data);

  void dispose();
}

/// Socket.IO connection with the access token. When the server rejects the
/// token (it expired), one API call refreshes it and the socket reconnects.
class SocketRealtime implements Realtime {
  SocketRealtime({
    required String url,
    required TokenStorage tokens,
    required this.refreshTokens,
  }) {
    _socket = io.io(
      url,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setAuthFn((send) {
            unawaited(
              tokens.read().then((t) => send({'token': t?.accessToken ?? ''})),
            );
          })
          .build(),
    );
    _socket
      ..onAny((event, data) {
        if (event == 'auth:error') {
          unawaited(_reauthenticate());
          return;
        }
        if (data is Map) {
          _events.add(RealtimeEvent(event, Map<String, dynamic>.from(data)));
        }
      })
      ..connect();
  }

  late final io.Socket _socket;

  /// Makes one authenticated API call so an expired token gets refreshed.
  final Future<void> Function() refreshTokens;
  final _events = StreamController<RealtimeEvent>.broadcast();
  bool _reauthenticating = false;

  Future<void> _reauthenticate() async {
    if (_reauthenticating) return;
    _reauthenticating = true;
    try {
      await refreshTokens();
      _socket.connect();
    } on Object {
      // Signed out or offline: the session controller handles both.
    } finally {
      _reauthenticating = false;
    }
  }

  @override
  Stream<RealtimeEvent> get events => _events.stream;

  @override
  Future<Map<String, dynamic>?> send(
    String event,
    Map<String, dynamic> data,
  ) async {
    if (!_socket.connected) return null;
    try {
      final reply = await _socket
          .emitWithAckAsync(event, data)
          .timeout(const Duration(seconds: 8));
      return reply is Map ? Map<String, dynamic>.from(reply) : null;
    } on TimeoutException {
      return null;
    }
  }

  @override
  void dispose() {
    _socket.dispose();
    unawaited(_events.close());
  }
}

/// The connection for whoever is signed in; null when signed out. A new user
/// gets a new connection.
final realtimeProvider = Provider<Realtime?>((ref) {
  final userId = ref.watch(
    sessionControllerProvider.select((s) => s.value?.id),
  );
  if (userId == null) return null;
  final realtime = SocketRealtime(
    url: ref.watch(appConfigProvider).apiBaseUrl,
    tokens: ref.read(tokenStorageProvider),
    // Any authenticated call refreshes an expired access token.
    refreshTokens: () => ref.read(meRepositoryProvider).fetch(),
  );
  ref.onDispose(realtime.dispose);
  return realtime;
});
