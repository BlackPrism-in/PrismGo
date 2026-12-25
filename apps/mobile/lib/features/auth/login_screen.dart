import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../core/phone.dart';
import '../../shared/motion.dart';
import '../../shared/widgets.dart';
import 'session_controller.dart';
import 'sign_scaffold.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _sentTo;
  String? _devCode;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (_busy) return;
    final phone = normalizeIndianMobile(_phone.text);
    if (phone == null) {
      setState(() => _error = 'Enter a valid 10-digit mobile number');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final devCode = await ref
          .read(sessionControllerProvider.notifier)
          .requestCode(phone);
      setState(() {
        _sentTo = phone;
        _devCode = devCode;
        _code.clear();
      });
    } catch (e) {
      setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    // Typing the 6th digit and pressing Done/Enter both land here; verify once.
    if (_busy || _sentTo == null) return;
    if (_code.text.length != 6) {
      setState(() => _error = 'Enter the 6-digit code');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .verifyCode(_sentTo!, _code.text);
      // The router redirects home once the session is set.
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = errorMessage(e);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final codeStep = _sentTo != null;

    return SignScaffold(
      headline: 'Where are you headed?',
      children: [
        if (!codeStep) ...[
          Text('Log in', style: theme.textTheme.headlineSmall),
          Text(
            'New here? Log in the same way to create your account.',
            style: TextStyle(color: context.tokens.fg2),
          ),
          const SizedBox(height: 20),
          TextField(
            key: const Key('phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            textInputAction: TextInputAction.send,
            decoration: const InputDecoration(
              labelText: 'Mobile number',
              hintText: '98123 45678',
              prefixText: '+91 ',
              helperText: "We'll send a 6-digit code on WhatsApp",
            ),
            onSubmitted: (_) => _sendCode(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _sendCode,
            child: Text(_busy ? 'Sending…' : 'Send code'),
          ),
        ] else ...[
          Text('Enter code', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Check WhatsApp on ${formatIndianMobile(_sentTo!)}.',
            style: TextStyle(color: context.tokens.fg2),
          ),
          if (_devCode != null) ...[
            const SizedBox(height: 12),
            Notice('Test code: $_devCode'),
          ],
          const SizedBox(height: 16),
          CodeBoxes(
            controller: _code,
            onChanged: (v) {
              setState(() {});
              if (v.length == 6) _verify();
            },
            onSubmitted: _verify,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy || _code.text.length != 6 ? null : _verify,
            child: Text(_busy ? 'Checking…' : 'Log in'),
          ),
          // Wraps instead of running off the side with large text.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _sentTo = null;
                        _error = null;
                      }),
                child: const Text('Change number'),
              ),
              TextButton(
                onPressed: _busy ? null : _sendCode,
                child: const Text('Resend code'),
              ),
            ],
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Notice(_error!, key: const Key('error'), bad: true),
        ],
      ],
    );
  }
}

/// One real text field (so autofill and paste work) drawn as six boxes.
class CodeBoxes extends StatelessWidget {
  const CodeBoxes({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final code = controller.text;
    return SizedBox(
      height: 58,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 6; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 58,
                      padding: const EdgeInsets.only(top: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i < code.length ? t.routeSoft : t.surface,
                        borderRadius: radiusControl,
                        border: Border.all(
                          width: 2,
                          color: i < code.length
                              ? t.route
                              : i == code.length
                              ? Tokens.action
                              : t.line,
                        ),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: land,
                        transitionBuilder: (child, a) =>
                            ScaleTransition(scale: a, child: child),
                        child: Text(
                          i < code.length ? code[i] : '',
                          key: ValueKey(i < code.length ? code[i] : ''),
                          textScaler: TextScaler.noScaling,
                          style: context.text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: TextField(
                key: const Key('code'),
                controller: controller,
                autofocus: true,
                showCursor: false,
                enableInteractiveSelection: false,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                textInputAction: TextInputAction.done,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: '6-digit code',
                  counterText: '',
                ),
                onChanged: onChanged,
                onSubmitted: (_) => onSubmitted(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
