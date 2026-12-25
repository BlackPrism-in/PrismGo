import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../shared/motion.dart';

/// The city from the website's front page: a car takes one trip across it, then parks.
/// The same drawing as apps/web/src/lib/city.ts, smaller. Decoration only.
class CityDrive extends StatefulWidget {
  const CityDrive({super.key});

  @override
  State<CityDrive> createState() => _CityDriveState();
}

class _CityDriveState extends State<CityDrive>
    with SingleTickerProviderStateMixin {
  late final _trip = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (calm(context)) {
      _trip.value = 0.4;
    } else if (_trip.value == 0) {
      _trip.forward();
    }
  }

  @override
  void dispose() {
    _trip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _City(CurvedAnimation(parent: _trip, curve: Curves.easeInOut)),
      ),
    ),
  );
}

const _ground = Color(0xFF0A3D31);
const _road = Color(0xFF1A6351);
const _side = Color(0xFF062C23);
const _tops = [Color(0xFF125645), Color(0xFF15604D), Color(0xFF104E3F)];
const _river = Color(0xFF1B7C74);
const _cols = [900.0, 1200.0, 1460.0, 1750.0, 2050.0, 2330.0];
const _rows = [140.0, 420.0, 700.0, 980.0, 1250.0];

double _riverX(double y) => 1345 - y * 0.12 + math.sin(y / 170) * 55;

class _Building {
  const _Building(this.box, this.height, this.top);

  final Rect box;
  final double height;
  final Color top;
}

/// The same city every time.
final List<_Building> _buildings = () {
  final rnd = math.Random(7);
  final out = <_Building>[];
  for (var c = 0; c < _cols.length - 1; c++) {
    for (var r = 0; r < _rows.length - 1; r++) {
      final cw = (_cols[c + 1] - _cols[c] - 60) / 3;
      final ch = (_rows[r + 1] - _rows[r] - 60) / 3;
      for (var i = 0; i < 9; i++) {
        final box = Rect.fromLTWH(
          _cols[c] + 35 + (i % 3) * cw,
          _rows[r] + 35 + (i ~/ 3) * ch,
          cw - 10 - rnd.nextDouble() * 14,
          ch - 10 - rnd.nextDouble() * 14,
        );
        final height = 0.04 + math.pow(rnd.nextDouble(), 2) * 0.13;
        final top = _tops[rnd.nextInt(3)];
        if (rnd.nextDouble() < 0.1 ||
            (box.center.dx - _riverX(box.center.dy)).abs() < 78) {
          continue;
        }
        out.add(_Building(box, height, top));
      }
    }
  }
  return out;
}();

final _route = () {
  const r = Radius.circular(34);
  return Path()
    ..moveTo(1750, 420)
    ..lineTo(1750, 666)
    ..arcToPoint(const Offset(1716, 700), radius: r)
    ..lineTo(1234, 700)
    ..arcToPoint(const Offset(1200, 734), radius: r, clockwise: false)
    ..lineTo(1200, 946)
    ..arcToPoint(const Offset(1166, 980), radius: r)
    ..lineTo(900, 980);
}();
final _metric = _route.computeMetrics().first;

class _City extends CustomPainter {
  _City(this.trip) : super(repaint: trip);

  final Animation<double> trip;

  @override
  void paint(Canvas canvas, Size size) {
    final car = _metric.getTangentForOffset(_metric.length * trip.value)!;
    final z = size.width / 620;
    final focus = Offset(size.width * 0.6, size.height * 0.48);
    Offset at(Offset p, [double up = 0]) =>
        focus + (p - car.position) * z / (1 - up);

    canvas
      ..clipRect(Offset.zero & size)
      ..drawColor(_ground, BlendMode.src)
      ..save()
      ..translate(focus.dx, focus.dy)
      ..scale(z)
      ..translate(-car.position.dx, -car.position.dy);
    Paint line(Color c, double w) => Paint()
      ..color = c
      ..strokeWidth = w
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final river = Path()..moveTo(_riverX(-300), -300);
    for (var y = -240.0; y < 1700; y += 60) {
      river.lineTo(_riverX(y), y);
    }
    canvas.drawPath(river, line(_river, 88));
    for (final x in _cols) {
      canvas.drawLine(Offset(x, -300), Offset(x, 1700), line(_road, 30));
    }
    for (final y in _rows) {
      canvas.drawLine(Offset(500, y), Offset(2900, y), line(_road, 30));
    }
    final dot = Paint()..color = Tokens.onSign;
    for (var d = 0.0; d < _metric.length; d += 17) {
      canvas.drawCircle(_metric.getTangentForOffset(d)!.position, 2.6, dot);
    }
    canvas
      ..drawPath(
        _metric.extractPath(0, _metric.length * trip.value),
        line(Tokens.action, 11),
      )
      ..drawCircle(const Offset(1750, 420), 15, Paint()..color = _ground)
      ..drawCircle(const Offset(1750, 420), 15, line(Tokens.onSign, 7))
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCircle(center: const Offset(900, 980), radius: 17),
          const Radius.circular(6),
        ),
        Paint()..color = Tokens.action,
      )
      ..save()
      ..translate(car.position.dx, car.position.dy)
      // Tangent angles count the other way round from canvas rotation.
      ..rotate(-car.angle);
    final beam = Path()
      ..moveTo(18, -7)
      ..lineTo(130, -34)
      ..lineTo(130, 34)
      ..lineTo(18, 7);
    canvas
      ..drawPath(
        beam,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x80FFF6DA), Color(0x00FFF6DA)],
          ).createShader(const Rect.fromLTRB(20, -34, 130, 34)),
      )
      ..translate(-23, -14)
      ..scale(1.15);
    paintCar(canvas);
    canvas
      ..restore()
      ..restore();

    // Buildings lean away from the camera; the nearest go on top.
    final view = (Offset.zero & size).inflate(120 * z);
    final seen =
        [
          for (final b in _buildings)
            if (view.contains(at(b.box.center))) b,
        ]..sort(
          (a, b) => (b.box.center - car.position).distanceSquared.compareTo(
            (a.box.center - car.position).distanceSquared,
          ),
        );
    final side = Paint()..color = _side;
    for (final b in seen) {
      final corners = [
        b.box.topLeft,
        b.box.topRight,
        b.box.bottomRight,
        b.box.bottomLeft,
      ];
      for (var i = 0; i < 4; i++) {
        final p = corners[i], q = corners[(i + 1) % 4];
        canvas.drawPath(
          Path()..addPolygon([
            at(p),
            at(q),
            at(q, b.height),
            at(p, b.height),
          ], true),
          side,
        );
      }
      canvas.drawRect(
        Rect.fromPoints(
          at(b.box.topLeft, b.height),
          at(b.box.bottomRight, b.height),
        ),
        Paint()..color = b.top,
      );
    }
  }

  @override
  bool shouldRepaint(_City old) => false;
}
