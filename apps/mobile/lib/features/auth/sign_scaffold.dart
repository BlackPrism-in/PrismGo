import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/logo.dart';
import '../../app/theme.dart';

/// Signed-out screens: the road sign above one short form.
class SignScaffold extends StatelessWidget {
  const SignScaffold({
    super.key,
    required this.headline,
    required this.children,
  });

  final String headline;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: t.surface,
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: t.sign,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Logo(fontSize: 24),
                        const SizedBox(height: 56),
                        Text(
                          headline,
                          style: context.text.displaySmall?.copyWith(
                            color: Tokens.onSign,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
