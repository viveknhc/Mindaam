import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/profile/data/me_repository.dart';

final FutureProvider<Terms> termsProvider = FutureProvider.autoDispose<Terms>(
  (ref) => ref.watch(meRepositoryProvider).terms(),
);

/// 18+ confirmation and terms acceptance. The API stores both with a
/// timestamp and the terms version.
class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({super.key});

  @override
  ConsumerState<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends ConsumerState<ConsentScreen> {
  var _adult = false;
  var _terms = false;
  var _busy = false;

  Future<void> _submit(Terms terms) async {
    setState(() => _busy = true);
    try {
      final me = await ref
          .read(meRepositoryProvider)
          .acceptTerms(terms.version);
      ref.read(sessionControllerProvider.notifier).setMe(me);
    } on Object catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final terms = ref.watch(termsProvider);
    return Scaffold(
      body: PageBody(
        children: [
          const SizedBox(height: 40),
          Text(l10n.consentTitle, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 24),
          ...terms.when(
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (e, _) => [
              Text(errorMessage(context, e)),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => ref.invalidate(termsProvider),
                child: Text(l10n.commonRetry),
              ),
            ],
            data: (t) => [
              CheckboxListTile(
                key: const Key('consent-age'),
                value: _adult,
                onChanged: (v) => setState(() => _adult = v ?? false),
                title: Text(l10n.consentAge),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              CheckboxListTile(
                key: const Key('consent-terms'),
                value: _terms,
                onChanged: (v) => setState(() => _terms = v ?? false),
                title: Text(l10n.consentTerms),
                subtitle: SelectableText(l10n.consentTermsLink(t.url)),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: l10n.commonContinue,
                busy: _busy,
                onPressed: _adult && _terms ? () => _submit(t) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
