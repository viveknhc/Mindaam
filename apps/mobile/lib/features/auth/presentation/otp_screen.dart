import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindaam/core/widgets/common.dart';
import 'package:mindaam/features/auth/application/session_controller.dart';
import 'package:mindaam/features/auth/data/auth_repository.dart';

const resendCooldown = Duration(seconds: 30);

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({
    required this.method,
    required this.destination,
    super.key,
  });

  final LoginMethod method;
  final String destination;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _code = TextEditingController();
  Timer? _timer;
  int _secondsLeft = resendCooldown.inSeconds;
  var _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = resendCooldown.inSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      setState(() => _secondsLeft--);
    });
  }

  Future<void> _verify() async {
    final code = _code.text;
    if (code.length != 6) {
      setState(() => _error = context.l10n.otpInvalidLength);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final tokens = await ref
          .read(authRepositoryProvider)
          .verifyCode(widget.method, widget.destination, code);
      // The router moves on once the session has the user.
      await ref.read(sessionControllerProvider.notifier).signIn(tokens);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _error = errorMessage(context, e));
      _code.clear();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      await ref
          .read(authRepositoryProvider)
          .requestCode(widget.method, widget.destination);
      if (!mounted) return;
      _startCooldown();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.otpResent)));
    } on Object catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        children: [
          Text(l10n.otpTitle, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            l10n.otpSentTo(widget.destination),
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 28),
          TextField(
            key: const Key('otp-input'),
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(letterSpacing: 12),
            decoration: InputDecoration(
              labelText: l10n.otpLabel,
              errorText: _error,
              counterText: '',
            ),
            onChanged: (v) {
              if (v.length == 6 && !_busy) unawaited(_verify());
            },
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: l10n.otpVerify,
            busy: _busy,
            onPressed: _verify,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _secondsLeft > 0 ? null : _resend,
            child: Text(
              _secondsLeft > 0
                  ? l10n.otpResendIn(_secondsLeft)
                  : l10n.otpResend,
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(l10n.otpChangeDestination),
          ),
        ],
      ),
    );
  }
}
