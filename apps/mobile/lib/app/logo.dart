import 'package:flutter/material.dart';

import 'theme.dart';

/// Wordmark: "Prism" in the sign's cream, "Go" in coral (matches the web app).
class Logo extends StatelessWidget {
  const Logo({super.key, this.fontSize = 32});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: 'Prism',
        style: TextStyle(
          fontFamily: 'Overpass',
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: Tokens.onSign,
          letterSpacing: -0.5,
          height: 1.2,
        ),
        children: const [
          TextSpan(
            text: 'Go',
            style: TextStyle(color: Tokens.action),
          ),
        ],
      ),
      semanticsLabel: 'PrismGo',
    );
  }
}
