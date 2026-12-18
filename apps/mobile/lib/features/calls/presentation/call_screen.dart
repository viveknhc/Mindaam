import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/calls/application/call_controller.dart';
import 'package:mindaam/features/calls/data/calls_repository.dart';
import 'package:mindaam/features/calls/media/call_media.dart';
import 'package:mindaam/l10n/gen/app_localizations.dart';

/// Full-screen call UI. The app opens it when a call starts or rings and
/// closes it after the summary; see `CallNavigator` in app.dart.
class CallScreen extends ConsumerWidget {
  const CallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final call = ref.watch(callControllerProvider);
    final controller = ref.read(callControllerProvider.notifier);
    if (call == null) return const Scaffold();
    return PopScope(
      // Leaving must go through Cancel / End / Done.
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: switch (call.phase) {
                  CallPhase.outgoing => _Ringing(
                    call: call,
                    actions: [
                      _RoundButton(
                        key: const Key('call-cancel'),
                        icon: Icons.call_end_rounded,
                        label: context.l10n.callCancel,
                        color: Colors.red.shade600,
                        onPressed: controller.cancel,
                      ),
                    ],
                  ),
                  CallPhase.incoming => _Ringing(
                    call: call,
                    actions: [
                      _RoundButton(
                        key: const Key('call-decline'),
                        icon: Icons.call_end_rounded,
                        label: context.l10n.callDecline,
                        color: Colors.red.shade600,
                        onPressed: controller.decline,
                      ),
                      _RoundButton(
                        key: const Key('call-accept'),
                        icon: call.type == CallType.video
                            ? Icons.videocam_rounded
                            : Icons.call_rounded,
                        label: context.l10n.callAccept,
                        color: Colors.green.shade600,
                        onPressed: controller.accept,
                      ),
                    ],
                  ),
                  CallPhase.connecting || CallPhase.live => _Live(call: call),
                  CallPhase.ended => _Summary(call: call),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PeerHeader extends StatelessWidget {
  const _PeerHeader({required this.name, required this.subtitle});
  final String name;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      children: [
        CircleAvatar(
          radius: 56,
          backgroundColor: scheme.primaryContainer,
          child: Text(
            name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: theme.textTheme.displaySmall?.copyWith(
              color: scheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          name,
          style: theme.textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          key: const Key('call-status'),
          style: theme.textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _Ringing extends StatelessWidget {
  const _Ringing({required this.call, required this.actions});
  final ActiveCall call;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final subtitle = call.phase == CallPhase.outgoing
        ? l10n.callCalling
        : call.type == CallType.video
        ? l10n.callIncomingVideo
        : l10n.callIncomingVoice;
    return Column(
      children: [
        const Spacer(),
        _PeerHeader(name: call.peerName, subtitle: subtitle),
        const Spacer(flex: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: actions,
        ),
      ],
    );
  }
}

class _Live extends ConsumerWidget {
  const _Live({required this.call});
  final ActiveCall call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(callControllerProvider.notifier);
    final media = ref.watch(callMediaProvider);
    // Media changes (the other person's video arriving) redraw the call.
    return ListenableBuilder(
      listenable: media.changes,
      builder: (context, _) => _layout(context, media, controller),
    );
  }

  Widget _layout(
    BuildContext context,
    CallMedia media,
    CallController controller,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final connecting = call.phase == CallPhase.connecting;
    final remote = media.remoteView();
    final local = media.localView();
    return Column(
      children: [
        if (!media.isReal)
          Card(
            key: const Key('call-no-media'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(l10n.callNoMedia, style: theme.textTheme.bodySmall),
            ),
          ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: remote != null && !connecting
                    ? ClipRRect(
                        key: const Key('call-remote-video'),
                        borderRadius: BorderRadius.circular(16),
                        child: remote,
                      )
                    : Center(
                        child: _PeerHeader(
                          name: call.peerName,
                          subtitle: connecting
                              ? l10n.callConnecting
                              : '', // The timer below shows the time.
                        ),
                      ),
              ),
              if (local != null)
                Positioned(
                  right: 12,
                  bottom: 12,
                  width: 110,
                  height: 160,
                  child: ClipRRect(
                    key: const Key('call-local-video'),
                    borderRadius: BorderRadius.circular(12),
                    child: local,
                  ),
                ),
            ],
          ),
        ),
        if (!connecting) ...[
          _Timer(since: call.liveSince!),
          if (call.isCaller && call.coinBalance != null) ...[
            const SizedBox(height: 4),
            Text(
              l10n.callCoinsLeft(call.coinBalance!),
              key: const Key('call-coins'),
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (call.isCaller && call.lowBalanceSecondsLeft != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.callLowBalance(call.lowBalanceSecondsLeft!),
              key: const Key('call-low-balance'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ],
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 12,
          children: [
            _RoundButton(
              icon: call.muted ? Icons.mic_off_rounded : Icons.mic_rounded,
              label: call.muted ? l10n.callUnmute : l10n.callMute,
              onPressed: connecting ? null : controller.toggleMute,
            ),
            _RoundButton(
              icon: call.speakerOn
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              label: l10n.callSpeaker,
              onPressed: connecting ? null : controller.toggleSpeaker,
            ),
            if (call.type == CallType.video)
              _RoundButton(
                icon: Icons.cameraswitch_rounded,
                label: l10n.callFlipCamera,
                onPressed: connecting ? null : controller.switchCamera,
              ),
            _RoundButton(
              key: const Key('call-end'),
              icon: Icons.call_end_rounded,
              label: l10n.callEnd,
              color: Colors.red.shade600,
              onPressed: controller.hangUp,
            ),
          ],
        ),
      ],
    );
  }
}

/// mm:ss since [since], ticking every second.
class _Timer extends StatefulWidget {
  const _Timer({required this.since});
  final DateTime since;

  @override
  State<_Timer> createState() => _TimerState();
}

class _TimerState extends State<_Timer> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = DateTime.now().difference(widget.since).inSeconds;
    final text =
        '${(s ~/ 60).toString().padLeft(2, '0')}:'
        '${(s % 60).toString().padLeft(2, '0')}';
    return Text(
      text,
      key: const Key('call-timer'),
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

String _outcomeText(AppLocalizations l10n, ActiveCall call) =>
    switch (call.outcome) {
      CallOutcome.declined => l10n.callDeclined,
      CallOutcome.cancelled => l10n.callCancelled,
      CallOutcome.missed => call.isCaller ? l10n.callNoAnswer : l10n.callMissed,
      CallOutcome.noCoins =>
        call.isCaller ? l10n.callNoCoinsCaller : l10n.callNoCoinsHost,
      CallOutcome.connectionLost => l10n.callConnectionLost,
      CallOutcome.failed =>
        call.error?.isNotEmpty ?? false ? call.error! : l10n.callFailed,
      CallOutcome.ended || null => l10n.callEnded,
    };

class _Summary extends ConsumerStatefulWidget {
  const _Summary({required this.call});
  final ActiveCall call;

  @override
  ConsumerState<_Summary> createState() => _SummaryState();
}

class _SummaryState extends ConsumerState<_Summary> {
  bool _rating = false;

  Future<void> _rate(int stars) async {
    setState(() => _rating = true);
    try {
      await ref.read(callControllerProvider.notifier).rate(stars);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _rating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final call = widget.call;
    final summary = call.summary;
    return Column(
      children: [
        const Spacer(),
        _PeerHeader(name: call.peerName, subtitle: _outcomeText(l10n, call)),
        const SizedBox(height: 28),
        if (summary != null)
          Card(
            key: const Key('call-summary'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _Row(
                    label: l10n.callDuration,
                    value: l10n.callMinutes(summary.billedMinutes),
                  ),
                  const Divider(height: 20),
                  if (call.isCaller)
                    _Row(
                      label: l10n.callCoinsSpent,
                      value: '${summary.coinsCharged}',
                    )
                  else
                    _Row(
                      label: l10n.callEarned,
                      value: rupees(summary.hostEarningPaise),
                    ),
                ],
              ),
            ),
          ),
        if (call.isCaller && call.wasLive) ...[
          const SizedBox(height: 24),
          Text(
            call.rated ? l10n.callRated : l10n.callRateTitle,
            style: theme.textTheme.titleMedium,
          ),
          if (!call.rated)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    key: Key('rate-$i'),
                    iconSize: 36,
                    onPressed: _rating ? null : () => _rate(i),
                    icon: Icon(
                      Icons.star_rounded,
                      color: Colors.amber.shade700,
                    ),
                  ),
              ],
            ),
        ],
        const Spacer(flex: 2),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('call-done'),
            onPressed: ref.read(callControllerProvider.notifier).dismiss,
            child: Text(l10n.callDone),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color? color;
  final Future<void> Function()? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = color ?? scheme.surfaceContainerHighest;
    final fg = color == null ? scheme.onSurface : Colors.white;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          onPressed: onPressed == null ? null : () => unawaited(onPressed!()),
          iconSize: 30,
          style: IconButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            fixedSize: const Size.square(68),
          ),
          icon: Icon(icon),
        ),
        const SizedBox(height: 6),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}
