import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/profile/data/me_repository.dart';
import 'package:mindaam/features/profile/domain/me.dart';
import 'package:mindaam/l10n/gen/app_localizations.dart';

String languageName(AppLocalizations l10n, String code) => switch (code) {
  'en' => l10n.langEn,
  'ml' => l10n.langMl,
  'ta' => l10n.langTa,
  'te' => l10n.langTe,
  'kn' => l10n.langKn,
  'hi' => l10n.langHi,
  _ => code,
};

/// The latest date of birth that is 18 today.
DateTime latestAdultDob(DateTime today) =>
    DateTime(today.year - 18, today.month, today.day);

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  DateTime? _dob;
  late Set<String> _languages;
  var _busy = false;
  var _submitted = false;

  @override
  void initState() {
    super.initState();
    final me = ref.read(sessionControllerProvider).value;
    _name = TextEditingController(text: me?.name ?? '');
    _dob = DateTime.tryParse(me?.dateOfBirth ?? '');
    _languages = {...?me?.languages};
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final latest = latestAdultDob(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(latest.year - 5, latest.month, latest.day),
      firstDate: DateTime(1920),
      lastDate: latest,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: context.l10n.profileDobPick,
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    final valid = _form.currentState!.validate();
    if (!valid || _dob == null || _languages.isEmpty) return;
    setState(() => _busy = true);
    try {
      final me = await ref
          .read(meRepositoryProvider)
          .updateProfile(
            name: _name.text.trim(),
            dateOfBirth: _dob,
            languages: supportedLanguages.where(_languages.contains).toList(),
          );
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
    final errorStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.error,
    );
    return Scaffold(
      body: Form(
        key: _form,
        child: PageBody(
          children: [
            const SizedBox(height: 40),
            Text(l10n.profileTitle, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 24),
            TextFormField(
              key: const Key('profile-name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: InputDecoration(labelText: l10n.profileName),
              validator: (v) {
                final n = (v ?? '').trim().length;
                return n >= 2 && n <= 40 ? null : l10n.profileNameInvalid;
              },
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickDob,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: l10n.profileDob,
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                  errorText: _submitted && _dob == null
                      ? l10n.profileDobRequired
                      : null,
                ),
                child: Text(
                  _dob == null
                      ? l10n.profileDobPick
                      : DateFormat.yMMMMd(
                          Localizations.localeOf(context).toString(),
                        ).format(_dob!),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.profileLanguages, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final code in supportedLanguages)
                  FilterChip(
                    label: Text(languageName(l10n, code)),
                    selected: _languages.contains(code),
                    onSelected: (on) => setState(
                      () => on ? _languages.add(code) : _languages.remove(code),
                    ),
                  ),
              ],
            ),
            if (_submitted && _languages.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l10n.profileLanguagesRequired, style: errorStyle),
              ),
            const SizedBox(height: 32),
            PrimaryButton(
              label: l10n.commonContinue,
              busy: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
