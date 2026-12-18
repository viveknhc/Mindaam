import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/profile/data/me_repository.dart';
import 'package:mindaam/features/profile/domain/me.dart';

/// One-time choice. Men become callers; women become hosts (after
/// verification). The API locks it once saved.
class GenderScreen extends ConsumerStatefulWidget {
  const GenderScreen({super.key});

  @override
  ConsumerState<GenderScreen> createState() => _GenderScreenState();
}

class _GenderScreenState extends ConsumerState<GenderScreen> {
  Gender? _selected;
  var _busy = false;

  Future<void> _submit() async {
    final gender = _selected;
    if (gender == null) return;
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.genderConfirmTitle),
        content: Text(l10n.genderConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.genderConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final me = await ref.read(meRepositoryProvider).setGender(gender);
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
    return Scaffold(
      body: PageBody(
        children: [
          const SizedBox(height: 40),
          Text(l10n.genderTitle, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(l10n.genderSubtitle, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 28),
          _Choice(
            icon: Icons.call_outlined,
            title: l10n.genderMale,
            detail: l10n.genderMaleDetail,
            selected: _selected == Gender.male,
            onTap: () => setState(() => _selected = Gender.male),
          ),
          const SizedBox(height: 12),
          _Choice(
            icon: Icons.verified_user_outlined,
            title: l10n.genderFemale,
            detail: l10n.genderFemaleDetail,
            selected: _selected == Gender.female,
            onTap: () => setState(() => _selected = Gender.female),
          ),
          const SizedBox(height: 28),
          PrimaryButton(
            label: l10n.commonContinue,
            busy: _busy,
            onPressed: _selected == null ? null : _submit,
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: selected ? scheme.primaryContainer : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),
          leading: Icon(icon, size: 30),
          title: Text(title),
          subtitle: Text(detail),
          trailing: selected
              ? Icon(Icons.check_circle, color: scheme.primary)
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
