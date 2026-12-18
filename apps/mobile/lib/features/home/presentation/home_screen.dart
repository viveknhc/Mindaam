import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindaam/core/router/app_router.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/profile/domain/me.dart';
import 'package:mindaam/l10n/gen/app_localizations.dart';

/// Placeholder home until the host list (callers) and verification (hosts)
/// screens are built. Shows that login and onboarding worked end to end.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(sessionControllerProvider).value;
    if (me == null) return const Scaffold();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isHost = me.gender == Gender.female;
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
      body: RefreshIndicator(
        onRefresh: () async {
          try {
            await ref.read(sessionControllerProvider.notifier).refreshMe();
          } on Object catch (e) {
            if (context.mounted) showError(context, e);
          }
        },
        child: PageBody(
          children: [
            Text(
              l10n.homeGreeting(me.name ?? ''),
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            if (isHost) ...[
              _StatCard(
                label: l10n.homeVerification,
                value: _verificationLabel(l10n, me.verificationStatus),
              ),
              const SizedBox(height: 12),
              _StatCard(
                label: l10n.homeEarnings,
                value: '₹${(me.earningsPaise / 100).toStringAsFixed(2)}',
              ),
              const SizedBox(height: 20),
              Text(l10n.homeHostNext, style: theme.textTheme.bodyMedium),
            ] else ...[
              _StatCard(
                label: l10n.homeCoins,
                value: l10n.homeCoinsValue(me.coinBalance),
              ),
              const SizedBox(height: 20),
              Text(l10n.homeCallerNext, style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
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
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Text(value, style: theme.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}
