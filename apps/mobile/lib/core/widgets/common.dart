import 'package:flutter/material.dart';
import 'package:mindaam/core/network/api_exception.dart';
import 'package:mindaam/l10n/gen/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// A message safe to show the user for any error.
String errorMessage(BuildContext context, Object error) {
  final l10n = context.l10n;
  if (error is ApiException) {
    if (error.isNetwork) return l10n.errorNetwork;
    if (error.message.isNotEmpty) return error.message;
  }
  return l10n.errorGeneric;
}

/// ₹ with two decimals, from paise.
String rupees(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';

/// ₹ without decimals when there are no paise, e.g. ₹99.
String rupeesWhole(int paise) =>
    paise % 100 == 0 ? '₹${paise ~/ 100}' : rupees(paise);

void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(errorMessage(context, error))));
}

/// Full-width primary button that shows a spinner while [busy].
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text(label),
    );
  }
}

/// Scrollable page body with standard padding that stays clear of the
/// keyboard and notches.
class PageBody extends StatelessWidget {
  const PageBody({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: children,
          ),
        ),
      ),
    );
  }
}
