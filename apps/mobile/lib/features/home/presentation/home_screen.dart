import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindaam/core/router/app_router.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/hosts/presentation/host_list_view.dart';
import 'package:mindaam/features/presence/application/presence_controller.dart';
import 'package:mindaam/features/profile/domain/me.dart';
import 'package:mindaam/l10n/gen/app_localizations.dart';

/// Men see their coins and the "Online now" host list. Women see their
/// verification status and earnings until the verification screens are built.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionControllerProvider).value;
    if (me == null) return const Scaffold();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isHost = me.gender == Gender.female;
    final greeting = Text(
      l10n.homeGreeting(me.name ?? ''),
      style: theme.textTheme.headlineSmall,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
        actions: [
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: isHost
          ? RefreshIndicator(
              onRefresh: () => _refreshMe(context, ref),
              child: PageBody(
                children: [
                  greeting,
                  const SizedBox(height: 20),
                  _StatCard(
                    key: const Key('home-verification'),
                    label: l10n.homeVerification,
                    value: _verificationLabel(l10n, me.verificationStatus),
                    onTap: () => context.push(Routes.verification),
                    action: switch (me.verificationStatus) {
                      VerificationStatus.notSubmitted ||
                      VerificationStatus.rejected ||
                      null => FilledButton(
                        key: const Key('home-get-verified'),
                        onPressed: () => context.push(Routes.verification),
                        child: Text(l10n.homeGetVerified),
                      ),
                      _ => null,
                    },
                  ),
                  if (me.verificationStatus == VerificationStatus.approved) ...[
                    const SizedBox(height: 12),
                    const _OnlineSwitch(),
                  ],
                  const SizedBox(height: 12),
                  _StatCard(
                    label: l10n.homeEarnings,
                    value: rupees(me.earningsPaise),
                  ),
                ],
              ),
            )
          : HostListView(
              onRefresh: () => _refreshMe(context, ref),
              header: [
                greeting,
                const SizedBox(height: 16),
                _StatCard(
                  key: const Key('home-coins'),
                  label: l10n.homeCoins,
                  value: l10n.homeCoinsValue(me.coinBalance),
                  onTap: () => context.push(Routes.coins),
                  action: FilledButton.tonal(
                    onPressed: () => context.push(Routes.coins),
                    child: Text(l10n.coinsBuy),
                  ),
                ),
              ],
            ),
    );
  }

  static Future<void> _refreshMe(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(sessionControllerProvider.notifier).refreshMe();
    } on Object catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  static String _verificationLabel(
    AppLocalizations l10n,
    VerificationStatus? s,
  ) => switch (s) {
    VerificationStatus.approved => l10n.verificationApproved,
    VerificationStatus.pending => l10n.verificationPending,
    VerificationStatus.rejected => l10n.verificationRejected,
    VerificationStatus.notSubmitted || null => l10n.verificationNotSubmitted,
  };
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    this.onTap,
    this.action,
    super.key,
  });
  final String label;
  final String value;
  final VoidCallback? onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 6),
                    Text(value, style: theme.textTheme.headlineSmall),
                  ],
                ),
              ),
              if (action != null)
                // The app theme makes buttons full width, which a Row
                // cannot lay out; size this one to its label instead.
                FilledButtonTheme(
                  data: FilledButtonThemeData(
                    style: theme.filledButtonTheme.style?.copyWith(
                      minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
                    ),
                  ),
                  child: action!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Verified hosts: go online to appear in the men's list.
class _OnlineSwitch extends ConsumerStatefulWidget {
  const _OnlineSwitch();

  @override
  ConsumerState<_OnlineSwitch> createState() => _OnlineSwitchState();
}

class _OnlineSwitchState extends ConsumerState<_OnlineSwitch> {
  bool _busy = false;

  Future<void> _set({required bool online}) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(presenceControllerProvider.notifier)
          .setOnline(online: online);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final online = ref.watch(presenceControllerProvider);
    return Card(
      color: online ? Colors.green.shade600.withValues(alpha: 0.15) : null,
      child: SwitchListTile(
        key: const Key('home-online'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        title: Text(online ? l10n.homeOnline : l10n.homeOffline),
        subtitle: Text(online ? l10n.homeOnlineHint : l10n.homeOfflineHint),
        value: online,
        onChanged: _busy ? null : (v) => _set(online: v),
      ),
    );
  }
}
