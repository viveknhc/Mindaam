import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:mindaam/features/calls/data/calls_repository.dart';
import 'package:mindaam/features/calls/media/call_media.dart';
import 'package:permission_handler/permission_handler.dart';

/// Call audio and video over Agora.
///
/// The API signs each token for the user's id as their Agora user account,
/// so this joins with that account rather than a number. One engine per
/// call: created on [join], released on [leave].
class AgoraCallMedia extends ChangeNotifier implements CallMedia {
  AgoraCallMedia({required this.userAccount});

  /// The signed-in user's id, read when a call starts.
  final String? Function() userAccount;

  RtcEngine? _engine;
  String? _channel;
  int? _remoteUid;
  bool _video = false;
  bool _devMode = false;

  @override
  bool get isReal => !_devMode;

  @override
  Listenable get changes => this;

  @override
  Future<void> join(JoinInfo info, {required bool video}) async {
    await leave();
    // The API's placeholder app id: no Agora project yet, so no media.
    _devMode = info.appId.startsWith('dev-');
    if (_devMode) {
      notifyListeners();
      return;
    }
    final account = userAccount();
    if (account == null) {
      throw const CallMediaException('Sign in again to make calls.');
    }
    await _askPermissions(video: video);

    final engine = createAgoraRtcEngine();
    _engine = engine;
    _channel = info.channelName;
    _video = video;
    try {
      await engine.initialize(
        RtcEngineContext(
          appId: info.appId,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );
      engine.registerEventHandler(
        RtcEngineEventHandler(
          onUserJoined: (_, uid, _) {
            _remoteUid = uid;
            notifyListeners();
          },
          onUserOffline: (_, uid, _) {
            if (_remoteUid == uid) {
              _remoteUid = null;
              notifyListeners();
            }
          },
          onError: (code, msg) => debugPrint('Agora error $code: $msg'),
        ),
      );
      await engine.enableAudio();
      if (video) {
        await engine.enableVideo();
        await engine.startPreview();
      }
      await engine.joinChannelWithUserAccount(
        token: info.rtcToken,
        channelId: info.channelName,
        userAccount: account,
        options: ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          publishMicrophoneTrack: true,
          publishCameraTrack: video,
          autoSubscribeAudio: true,
          autoSubscribeVideo: video,
        ),
      );
      notifyListeners();
    } on Object catch (e) {
      debugPrint('Agora join failed: $e');
      await leave();
      throw const CallMediaException(
        "Couldn't connect the call audio. Check your internet and try again.",
      );
    }
  }

  /// Android asks at run time; iOS and browsers prompt on first use.
  Future<void> _askPermissions({required bool video}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final results = await [
      Permission.microphone,
      if (video) Permission.camera,
    ].request();
    if (results[Permission.microphone]?.isGranted != true) {
      throw const CallMediaException(
        'Allow microphone access in Settings to make calls.',
      );
    }
    if (video && results[Permission.camera]?.isGranted != true) {
      throw const CallMediaException(
        'Allow camera access in Settings to make video calls.',
      );
    }
  }

  @override
  Future<void> leave() async {
    final engine = _engine;
    _engine = null;
    _channel = null;
    _remoteUid = null;
    if (engine == null) return;
    notifyListeners();
    try {
      await engine.leaveChannel();
      if (_video) await engine.stopPreview();
    } on Object catch (e) {
      debugPrint('Agora leave failed: $e');
    } finally {
      await engine.release();
    }
  }

  @override
  Future<void> setMuted({required bool muted}) async =>
      _engine?.muteLocalAudioStream(muted);

  @override
  Future<void> setSpeakerOn({required bool on}) async {
    // Browsers pick the output device themselves.
    if (kIsWeb) return;
    await _engine?.setEnableSpeakerphone(on);
  }

  @override
  Future<void> switchCamera() async {
    if (kIsWeb || !_video) return;
    await _engine?.switchCamera();
  }

  @override
  Widget? remoteView() {
    final engine = _engine;
    final uid = _remoteUid;
    final channel = _channel;
    if (!_video || engine == null || uid == null || channel == null) {
      return null;
    }
    return AgoraVideoView(
      key: ValueKey('remote-$uid'),
      controller: VideoViewController.remote(
        rtcEngine: engine,
        canvas: VideoCanvas(uid: uid),
        connection: RtcConnection(channelId: channel),
      ),
    );
  }

  @override
  Widget? localView() {
    final engine = _engine;
    if (!_video || engine == null) return null;
    return AgoraVideoView(
      controller: VideoViewController(
        rtcEngine: engine,
        canvas: const VideoCanvas(uid: 0),
      ),
    );
  }
}
