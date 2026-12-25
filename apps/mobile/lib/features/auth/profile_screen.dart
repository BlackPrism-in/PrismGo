import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/widgets.dart';
import 'session_controller.dart';
import 'sign_scaffold.dart';

/// Shown once after a new number's first login.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_name.text.trim().length < 2) {
      setState(() => _error = 'Enter your full name');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .saveProfile(name: _name.text.trim(), email: _email.text.trim());
      // The router moves on once the name is saved.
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
    return SignScaffold(
      headline: 'Welcome to PrismGo',
      children: [
        Text('What should we call you?', style: context.text.headlineSmall),
        Text(
          'HODs and drivers see this name on your trips.',
          style: TextStyle(color: context.tokens.fg2),
        ),
        const SizedBox(height: 20),
        TextField(
          key: const Key('profile-name'),
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'Work email (optional)'),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('profile-save'),
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving…' : 'Continue'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Notice(_error!, bad: true),
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: () =>
              ref.read(sessionControllerProvider.notifier).logout(),
          child: const Text('Log out'),
        ),
      ],
    );
  }
}
