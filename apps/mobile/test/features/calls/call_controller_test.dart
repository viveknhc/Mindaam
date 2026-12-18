import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/core/realtime/realtime.dart';
import 'package:mindaam/features/calls/application/call_controller.dart';
import 'package:mindaam/features/calls/data/calls_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_realtime.dart';

class _Repo extends Mock implements CallsRepository {}

const _join = {
  'callId': 'c1',
  'channelName': 'c_c1',
  'rtcToken': 'tok',
  'appId': 'dev-agora-app-id',
};

void main() {
  late _Repo repo;
  late FakeRealtime realtime;
  late ProviderContainer container;

  setUp(() {
    repo = _Repo();
    realtime = FakeRealtime()..reply = (_) => {'ok': true};
    container = ProviderContainer(
      overrides: [
        callsRepositoryProvider.overrideWithValue(repo),
        realtimeProvider.overrideWithValue(realtime),
      ],
    )..listen(callControllerProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  CallController controller() =>
      container.read(callControllerProvider.notifier);
  ActiveCall? call() => container.read(callControllerProvider);

  Future<void> startAsCaller() async {
    when(() => repo.start('h1', CallType.video)).thenAnswer(
      (_) async => const StartedCall(
        callId: 'c1',
        coinsPerMinute: 40,
        ringTimeoutSeconds: 30,
      ),
    );
    await controller().startCall(
      hostId: 'h1',
      hostName: 'Meera',
      type: CallType.video,
      coinBalance: 500,
    );
  }

  group('caller', () {
    test('rings, goes live when accepted, and ends with a summary', () async {
      await startAsCaller();
      expect(call()!.phase, CallPhase.outgoing);
      expect(call()!.callId, 'c1');
      expect(call()!.coinsPerMinute, 40);

      realtime.push('call:accepted', _join);
      await pumpEventQueue();
      expect(call()!.phase, CallPhase.live);
      expect(call()!.liveSince, isNotNull);
      // First heartbeat goes out over the socket straight away.
      expect(realtime.sent.last.$1, 'call:heartbeat');
      expect(realtime.sent.last.$2, {'callId': 'c1'});

      realtime.push('call:charged', {
        'callId': 'c1',
        'minute': 1,
        'coinBalance': 460,
      });
      expect(call()!.coinBalance, 460);
      expect(call()!.minutesBilled, 1);

      realtime.push('call:ended', {
        'callId': 'c1',
        'reason': 'INSUFFICIENT_COINS',
        'billedMinutes': 12,
        'coinsCharged': 480,
        'hostEarningPaise': 6000,
      });
      expect(call()!.phase, CallPhase.ended);
      expect(call()!.outcome, CallOutcome.noCoins);
      expect(call()!.summary!.coinsCharged, 480);

      controller().dismiss();
      expect(call(), isNull);
    });

    test('shows declined when she turns it down', () async {
      await startAsCaller();
      realtime.push('call:declined', {'callId': 'c1'});
      expect(call()!.outcome, CallOutcome.declined);
      expect(call()!.wasLive, isFalse);
    });

    test('ignores events for another call', () async {
      await startAsCaller();
      realtime.push('call:declined', {'callId': 'other'});
      expect(call()!.phase, CallPhase.outgoing);
    });

    test('stays idle and rethrows when the server refuses', () async {
      when(() => repo.start('h1', CallType.video)).thenThrow(
        const ApiException(code: 'HOST_BUSY', message: 'She is busy.'),
      );
      await expectLater(
        controller().startCall(
          hostId: 'h1',
          hostName: 'Meera',
          type: CallType.video,
          coinBalance: 500,
        ),
        throwsA(isA<ApiException>()),
      );
      expect(call(), isNull);
    });

    test('cancel stops ringing and tells the server', () async {
      await startAsCaller();
      when(() => repo.cancel('c1')).thenAnswer((_) async {});
      await controller().cancel();
      expect(call(), isNull);
      verify(() => repo.cancel('c1')).called(1);
    });
  });

  group('host', () {
    void ring() => realtime.push('call:incoming', {
      'callId': 'c1',
      'callerId': 'u1',
      'callerName': 'Arun',
      'callType': 'AUDIO',
    });

    test('accepts, goes live, hangs up and sees her earnings', () async {
      ring();
      expect(call()!.phase, CallPhase.incoming);
      expect(call()!.role, CallRole.host);
      expect(call()!.type, CallType.audio);
      expect(call()!.peerName, 'Arun');

      when(
        () => repo.accept('c1'),
      ).thenAnswer((_) async => JoinInfo.fromJson(_join));
      await controller().accept();
      expect(call()!.phase, CallPhase.live);

      when(() => repo.end('c1')).thenAnswer(
        (_) async => const CallSummary(
          reason: 'HOST_HUNG_UP',
          billedMinutes: 3,
          coinsCharged: 30,
          hostEarningPaise: 450,
        ),
      );
      await controller().hangUp();
      expect(call()!.outcome, CallOutcome.ended);
      expect(call()!.summary!.hostEarningPaise, 450);
    });

    test('decline closes the call and tells the server', () async {
      ring();
      when(() => repo.decline('c1')).thenAnswer((_) async {});
      await controller().decline();
      expect(call(), isNull);
      verify(() => repo.decline('c1')).called(1);
    });

    test('shows the caller hung up while ringing', () {
      ring();
      realtime.push('call:cancelled', {'callId': 'c1'});
      expect(call()!.outcome, CallOutcome.cancelled);
    });

    test('a failed accept ends with the server message', () async {
      ring();
      when(() => repo.accept('c1')).thenThrow(
        const ApiException(
          code: 'CALL_NOT_ACTIVE',
          message: 'This call has timed out.',
        ),
      );
      await controller().accept();
      expect(call()!.outcome, CallOutcome.failed);
      expect(call()!.error, 'This call has timed out.');
    });
  });
}
