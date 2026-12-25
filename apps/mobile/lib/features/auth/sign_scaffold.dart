import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/logo.dart';
import '../../app/theme.dart';
import '../../shared/motion.dart';
import 'city.dart';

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
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: t.surface,
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  const Positioned.fill(child: CityDrive()),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xB30A3D31),
                            Color(0x000A3D31),
                            Color(0xFF0A3D31),
                          ],
                          stops: [0, 0.4, 0.92],
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Logo(fontSize: 24),
                          // Makes room for the form while the keyboard is up.
                          AnimatedContainer(
                            duration: Duration(
                              milliseconds: calm(context) ? 0 : 320,
                            ),
                            curve: travel,
                            height: typing ? 20 : 150,
                          ),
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
                ],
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
