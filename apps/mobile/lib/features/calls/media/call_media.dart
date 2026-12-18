import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/calls/data/calls_repository.dart';
import 'package:mindaam/features/calls/media/agora_call_media.dart';

/// The audio and video of a call. The call itself (ringing, billing, ending)
/// is run by the server; this only carries the media.
abstract class CallMedia {
  /// False for [NoCallMedia]: the call works but nobody hears anything.
  bool get isReal;

  Future<void> join(JoinInfo info, {required bool video});
  Future<void> leave();
  Future<void> setMuted({required bool muted});
  Future<void> setSpeakerOn({required bool on});
  Future<void> switchCamera();

  /// The other person's video, or null to show their photo instead.
  Widget? remoteView();

  /// Your own camera preview, or null.
  Widget? localView();

  /// Fires when [remoteView] or [localView] change, e.g. when the other
  /// person's video arrives.
  Listenable get changes;
}

/// Thrown by [CallMedia.join] when this device can't carry the call, with a
/// message to show the user.
class CallMediaException implements Exception {
  const CallMediaException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Used until an Agora project is set up (the API returns a `dev-` app id).
/// Ringing, the timer and per-minute billing all still run for real.
class NoCallMedia implements CallMedia {
  @override
  bool get isReal => false;

  @override
  Future<void> join(JoinInfo info, {required bool video}) async {}

  @override
  Future<void> leave() async {}

  @override
  Future<void> setMuted({required bool muted}) async {}

  @override
  Future<void> setSpeakerOn({required bool on}) async {}

  @override
  Future<void> switchCamera() async {}

  @override
  Widget? remoteView() => null;

  @override
  Widget? localView() => null;

  @override
  Listenable get changes => const _NeverChanges();
}

class _NeverChanges implements Listenable {
  const _NeverChanges();
  @override
  void addListener(VoidCallback listener) {}
  @override
  void removeListener(VoidCallback listener) {}
}

/// Agora carries the media. While the API hands out a `dev-` app id it
/// behaves like [NoCallMedia], so calls still work without an Agora project.
final callMediaProvider = Provider<CallMedia>((ref) {
  final media = AgoraCallMedia(
    userAccount: () => ref.read(sessionControllerProvider).value?.id,
  );
  ref.onDispose(media.dispose);
  return media;
});
