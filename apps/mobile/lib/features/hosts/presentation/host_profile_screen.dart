import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindaam/core/router/app_router.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/calls/application/call_controller.dart';
import 'package:mindaam/features/calls/data/calls_repository.dart';
import 'package:mindaam/features/hosts/application/host_list_controller.dart';
import 'package:mindaam/features/hosts/domain/host.dart';
import 'package:mindaam/features/hosts/presentation/host_widgets.dart';

/// A host's profile with her prices and the call buttons.
class HostProfileScreen extends ConsumerWidget {
  const HostProfileScreen({required this.hostId, super.key});
  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(hostProfileProvider(hostId));
    return Scaffold(
      appBar: AppBar(),
      body: switch (profile) {
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(hostProfileProvider(hostId).future),
          child: _Profile(host: value),
        ),
        AsyncError(:final error) => Center(
          key: const Key('host-error'),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.hostLoadFailed,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(errorMessage(context, error), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: () => ref.invalidate(hostProfileProvider(hostId)),
                  child: Text(l10n.commonRetry),
                ),
              ],
            ),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Profile extends ConsumerWidget {
  const _Profile({required this.host});
  final Host host;

  Future<void> _call(
    BuildContext context,
    WidgetRef ref,
    CallType type,
  ) async {
    final l10n = context.l10n;
    final price = type == CallType.video
        ? host.videoCoinsPerMinute
        : host.audioCoinsPerMinute;
    final coins = ref.read(sessionControllerProvider).value?.coinBalance ?? 0;
    if (coins < price) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.hostNeedCoins(price)),
            action: SnackBarAction(
              label: l10n.coinsBuy,
              onPressed: () => unawaited(context.push(Routes.coins)),
            ),
          ),
        );
      return;
    }
    try {
      await ref
          .read(callControllerProvider.notifier)
          .startCall(
            hostId: host.id,
            hostName: host.name,
            type: type,
            coinBalance: coins,
          );
    } on Object catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final canCall = host.canBeCalled;
    return PageBody(
      children: [
        Center(child: HostAvatar(host: host, size: 160)),
        const SizedBox(height: 16),
        Text(
          hostTitle(context, host),
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            HostStatus(host: host),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.star_rounded,
                  size: 18,
                  color: Colors.amber.shade700,
                ),
                const SizedBox(width: 2),
                Text(hostRatingLabel(context, host)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),
        _CallButton(
          key: const Key('call-video'),
          icon: Icons.videocam_rounded,
          label: l10n.hostVideoCall,
          price: l10n.hostCoinsPerMinute(host.videoCoinsPerMinute),
          filled: true,
          onPressed: canCall
              ? () => unawaited(_call(context, ref, CallType.video))
              : null,
        ),
        const SizedBox(height: 10),
        _CallButton(
          key: const Key('call-voice'),
          icon: Icons.call_rounded,
          label: l10n.hostVoiceCall,
          price: l10n.hostCoinsPerMinute(host.audioCoinsPerMinute),
          filled: false,
          onPressed: canCall
              ? () => unawaited(_call(context, ref, CallType.audio))
              : null,
        ),
        if (!canCall) ...[
          const SizedBox(height: 10),
          Text(
            l10n.hostCannotCall,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
        if (host.languages.isNotEmpty) ...[
          const SizedBox(height: 28),
          Text(l10n.hostLanguages, style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(hostLanguages(context, host)),
        ],
        if (host.bio?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 20),
          Text(l10n.hostAbout, style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(host.bio!.trim()),
        ],
      ],
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.icon,
    required this.label,
    required this.price,
    required this.filled,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final String price;
  final bool filled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      children: [
        Icon(icon),
        const SizedBox(width: 10),
        Expanded(child: Text(label)),
        Text(price),
      ],
    );
    return filled
        ? FilledButton(onPressed: onPressed, child: child)
        : OutlinedButton(onPressed: onPressed, child: child);
  }
}
