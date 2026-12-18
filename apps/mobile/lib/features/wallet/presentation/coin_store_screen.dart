import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/config/app_config.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/wallet/data/wallet_repository.dart';

final FutureProvider<WalletSummary> walletSummaryProvider =
    FutureProvider.autoDispose<WalletSummary>(
      (ref) => ref.watch(walletRepositoryProvider).summary(),
      retry: (_, _) => null,
    );

/// Coin packs. In development a tap credits coins through the API's test
/// purchase mode; store purchases arrive with module 8.
class CoinStoreScreen extends ConsumerStatefulWidget {
  const CoinStoreScreen({super.key});

  @override
  ConsumerState<CoinStoreScreen> createState() => _CoinStoreScreenState();
}

class _CoinStoreScreenState extends ConsumerState<CoinStoreScreen> {
  String? _buying;

  Future<void> _buy(CoinPack pack) async {
    final l10n = context.l10n;
    if (!ref.read(appConfigProvider).isDev) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.coinsStoreSoon)),
      );
      return;
    }
    setState(() => _buying = pack.id);
    try {
      final balance = await ref
          .read(walletRepositoryProvider)
          .buyWithTestPurchase(pack);
      final session = ref.read(sessionControllerProvider.notifier);
      final me = ref.read(sessionControllerProvider).value;
      if (me != null) session.setMe(me.copyWith(coinBalance: balance));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.coinsAdded(pack.coins))));
    } on Object catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _buying = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final balance =
        ref.watch(sessionControllerProvider).value?.coinBalance ?? 0;
    final summary = ref.watch(walletSummaryProvider);
    final isDev = ref.watch(appConfigProvider).isDev;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.coinsTitle)),
      body: PageBody(
        children: [
          Text(
            l10n.homeCoinsValue(balance),
            key: const Key('coins-balance'),
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            isDev ? l10n.coinsTestMode : l10n.coinsStoreSoon,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          ...switch (summary) {
            AsyncData(:final value) => [
              for (final pack in value.packs) ...[
                Card(
                  color: pack.highlighted
                      ? theme.colorScheme.primaryContainer
                      : null,
                  child: ListTile(
                    key: Key('pack-${pack.id}'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: Icon(
                      Icons.toll_rounded,
                      color: Colors.amber.shade700,
                      size: 32,
                    ),
                    title: Text(
                      l10n.homeCoinsValue(pack.coins),
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: pack.name.isEmpty ? null : Text(pack.name),
                    trailing: _buying == pack.id
                        ? const SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : FilledButton.tonal(
                            onPressed: _buying == null
                                ? () => _buy(pack)
                                : null,
                            child: Text(rupeesWhole(pack.pricePaise)),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
            AsyncError(:final error) => [
              Text(errorMessage(context, error)),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => ref.invalidate(walletSummaryProvider),
                child: Text(l10n.commonRetry),
              ),
            ],
            _ => [
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
        ],
      ),
    );
  }
}
