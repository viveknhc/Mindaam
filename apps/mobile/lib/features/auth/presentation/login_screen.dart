import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindaam/core/router/app_router.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/data/auth_repository.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _input = TextEditingController();
  LoginMethod _method = LoginMethod.phone;
  var _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final destination = normalizeDestination(_method, _input.text);
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).requestCode(_method, destination);
      if (mounted) await context.push(Routes.otpFor(_method, destination));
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
    final isPhone = _method == LoginMethod.phone;
    return Scaffold(
      body: Form(
        key: _form,
        child: PageBody(
          children: [
            const SizedBox(height: 40),
            Text(l10n.loginTitle, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(l10n.loginSubtitle, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 32),
            SegmentedButton<LoginMethod>(
              segments: [
                ButtonSegment(
                  value: LoginMethod.phone,
                  label: Text(l10n.loginMethodPhone),
                  icon: const Icon(Icons.phone_iphone),
                ),
                ButtonSegment(
                  value: LoginMethod.email,
                  label: Text(l10n.loginMethodEmail),
                  icon: const Icon(Icons.mail_outline),
                ),
              ],
              selected: {_method},
              onSelectionChanged: (s) => setState(() {
                _method = s.first;
                _input.clear();
                _form.currentState?.reset();
              }),
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('login-input'),
              controller: _input,
              autofocus: true,
              keyboardType: isPhone
                  ? TextInputType.phone
                  : TextInputType.emailAddress,
              autofillHints: [
                if (isPhone)
                  AutofillHints.telephoneNumberNational
                else
                  AutofillHints.email,
              ],
              inputFormatters: [
                if (isPhone) ...[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
              ],
              decoration: InputDecoration(
                labelText: isPhone
                    ? l10n.loginPhoneLabel
                    : l10n.loginEmailLabel,
                prefixText: isPhone ? '+91 ' : null,
              ),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (v) {
                final value = v ?? '';
                if (isPhone) {
                  return isValidLocalPhone(value)
                      ? null
                      : l10n.loginPhoneInvalid;
                }
                return isValidEmail(value) ? null : l10n.loginEmailInvalid;
              },
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              key: const Key('login-submit'),
              label: l10n.loginSendCode,
              busy: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
