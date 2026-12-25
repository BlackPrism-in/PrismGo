import 'package:flutter/material.dart';

import 'theme.dart';

/// The mark and the name, for the green sign (matches the web app).
class Logo extends StatelessWidget {
  const Logo({super.key, this.fontSize = 32});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    // The mark grows with the name when someone uses larger text.
    final mark = MediaQuery.textScalerOf(context).scale(fontSize) * 1.15;
    return Semantics(
      label: 'PrismGo',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(size: Size(mark * 0.79, mark), painter: const _Mark()),
          SizedBox(width: fontSize * 0.36),
          Text.rich(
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
          ),
        ],
      ),
    );
  }
}

/// A "P" drawn as a route that ends at the drop-off square. Same measurements as
/// tool/make_icon.py, cropped to the mark (25.75 x 32.5 units).
class _Mark extends CustomPainter {
  const _Mark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / 32.5);
    canvas.translate(-11.5, -8.5);
    canvas.drawPath(
      Path()
        ..moveTo(14.5, 38)
        ..lineTo(14.5, 11.5)
        ..lineTo(26, 11.5)
        ..arcToPoint(const Offset(26, 28), radius: const Radius.circular(8.25)),
      Paint()
        ..color = Tokens.onSign
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(19.5, 24, 8, 8),
        const Radius.circular(1.6),
      ),
      Paint()..color = Tokens.action,
    );
  }

  @override
  bool shouldRepaint(_Mark old) => false;
}
