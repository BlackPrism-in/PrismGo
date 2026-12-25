import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';

/// PrismGo moves along a route. [travel] is for things that move, [land] for things
/// that arrive. The guide is docs/design-system.md, "Motion".
const travel = Cubic(0.3, 0.7, 0.2, 1);
const land = Cubic(0.34, 1.45, 0.5, 1);

/// True when the phone asks for less motion.
bool calm(BuildContext context) => MediaQuery.disableAnimationsOf(context);

Duration _ms(BuildContext context, int ms) =>
    calm(context) ? Duration.zero : Duration(milliseconds: ms);

/// The car from above, driving right. It always means "where we are now".
class CarTop extends StatelessWidget {
  const CarTop({super.key, this.width = 28});

  final double width;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(width, width * 0.6), painter: const _Car());
}

class _Car extends CustomPainter {
  const _Car();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40);
    paintCar(canvas);
  }

  @override
  bool shouldRepaint(_Car old) => false;
}

/// Draws the car in a 40 x 24 box.
void paintCar(Canvas canvas) {
  void box(double x, double y, double w, double h, double r, Color c) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        Paint()..color = c,
      );
  box(1, 2, 38, 20, 7, Tokens.onSign);
  box(23, 5, 6, 14, 2.5, Tokens.onAction);
  box(7, 5, 4.5, 14, 2.2, Tokens.onAction);
  box(36, 4.5, 3, 4, 1.5, Tokens.action);
  box(36, 15.5, 3, 4, 1.5, Tokens.action);
}

/// Slides its child in the first time it shows, a little later for each [index].
class Arrive extends StatelessWidget {
  const Arrive({super.key, this.index = 0, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wait = math.min(index, 5) * 55;
    final total = 420 + wait;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _ms(context, total),
      curve: Interval(wait / total, 1, curve: travel),
      child: child,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - v)),
          child: child,
        ),
      ),
    );
  }
}

/// Two to four answers on one track; the thumb slides to the chosen one.
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.icons,
  });

  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelected;
  final List<IconData>? icons;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final at = options.indexOf(selected ?? '');
    final x = options.length < 2 ? 0.0 : -1 + 2 * at / (options.length - 1);
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: t.sunken,
        shape: const StadiumBorder(),
      ),
      child: Stack(
        children: [
          if (at >= 0)
            Positioned.fill(
              child: AnimatedAlign(
                duration: _ms(context, 380),
                curve: land,
                alignment: Alignment(x, 0),
                child: FractionallySizedBox(
                  widthFactor: 1 / options.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: t.route,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ),
            ),
          Row(
            children: [
              for (final (i, o) in options.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == at,
                    inMutuallyExclusiveGroup: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onSelected(o);
                      },
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.fromLTRB(8, 3, 8, 0),
                        alignment: Alignment.center,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              if (icons != null) ...[
                                Icon(
                                  icons![i],
                                  size: 18,
                                  color: i == at ? t.onRoute : t.fg2,
                                ),
                                const SizedBox(width: 6),
                              ],
                              AnimatedDefaultTextStyle(
                                duration: _ms(context, 200),
                                style: context.text.titleSmall!.copyWith(
                                  color: i == at ? t.onRoute : t.fg2,
                                  fontWeight: i == at
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                                child: Text(o),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A track you drag or tap. Screen readers get one adjustable control.
class _Track extends StatelessWidget {
  const _Track({
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.say,
    required this.onChanged,
    required this.track,
    required this.thumb,
  });

  final int value, min, max;
  final String label;
  final String Function(int value) say;
  final ValueChanged<int> onChanged;
  final Widget track;
  final Widget thumb;

  void _set(int next) {
    final to = next.clamp(min, max);
    if (to == value) return;
    HapticFeedback.selectionClick();
    onChanged(to);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      int at(Offset p) =>
          min + ((p.dx - 24) / (box.maxWidth - 48) * (max - min)).round();
      final up = math.min(max, value + 1);
      final down = math.max(min, value - 1);
      return Semantics(
        container: true,
        slider: true,
        label: label,
        value: say(value),
        increasedValue: say(up),
        decreasedValue: say(down),
        onIncrease: value < max ? () => _set(up) : null,
        onDecrease: value > min ? () => _set(down) : null,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _set(at(d.localPosition)),
          onHorizontalDragUpdate: (d) => _set(at(d.localPosition)),
          child: SizedBox(
            height: 48,
            child: Stack(
              children: [
                Positioned.fill(child: track),
                Align(
                  alignment: Alignment(-1 + 2 * (value - min) / (max - min), 0),
                  child: Container(
                    width: 40,
                    height: 40,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Tokens.onSign,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x59062C23),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: thumb,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// The colours of a day from midnight to midnight.
const dayGradient = LinearGradient(
  colors: [
    Color(0xFF1D2F55),
    Color(0xFF2C3F6E),
    Color(0xFFF3A77C),
    Color(0xFFFFE2A0),
    Color(0xFFBFE6EF),
    Color(0xFFFFE2A0),
    Color(0xFFF08A5D),
    Color(0xFF3A3A6B),
    Color(0xFF1D2F55),
  ],
  stops: [0, .19, .26, .34, .5, .68, .76, .83, 1],
);

class _Hours extends StatelessWidget {
  const _Hours(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final h in const ['12 am', '6 am', '12 pm', '6 pm', '12 am'])
            Text(
              h,
              textScaler: TextScaler.noScaling,
              style: context.text.bodySmall?.copyWith(color: color),
            ),
        ],
      ),
    ),
  );
}

/// A whole day on one track, in steps of 15 minutes.
class TimeSlider extends StatelessWidget {
  const TimeSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.earliest,
  });

  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  /// Times before this can't be picked, and are shaded.
  final TimeOfDay? earliest;

  static const _last = 95;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final e = earliest;
    final first = e == null
        ? 0
        : math.min(_last, ((e.hour * 60 + e.minute) / 15).ceil());
    final step = (value.hour * 60 + value.minute) ~/ 15;
    final day = step >= 24 && step < 73;
    return Column(
      children: [
        _Track(
          value: step,
          min: 0,
          max: _last,
          label: 'Pickup time',
          say: (n) => TimeOfDay(
            hour: n * 15 ~/ 60,
            minute: n * 15 % 60,
          ).format(context),
          onChanged: (n) {
            final m = math.max(first, n) * 15;
            onChanged(TimeOfDay(hour: m ~/ 60, minute: m % 60));
          },
          track: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: dayGradient),
              child: LayoutBuilder(
                builder: (context, box) => Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: first == 0
                        ? 0
                        : 24 + (box.maxWidth - 48) * first / _last,
                    color: t.surface.withValues(alpha: 0.75),
                  ),
                ),
              ),
            ),
          ),
          thumb: Icon(
            day ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            size: 20,
            color: day ? const Color(0xFF7D4A00) : const Color(0xFF1D2F55),
          ),
        ),
        _Hours(t.fg3),
      ],
    );
  }
}

/// Seats that fill as you slide. Bigger groups use the plus button.
class PeopleSlider extends StatelessWidget {
  const PeopleSlider({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  static const seats = 12;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shown = math.min(value, seats);
    return _Track(
      value: shown,
      min: 1,
      max: seats,
      label: 'People travelling',
      say: (n) => '${n == shown ? value : n}',
      onChanged: onChanged,
      track: Container(
        decoration: ShapeDecoration(
          color: t.sunken,
          shape: const StadiumBorder(),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < seats; i++)
              SizedBox(
                width: 20,
                child: AnimatedScale(
                  scale: i < shown ? 1.1 : 0.75,
                  duration: _ms(context, 300),
                  curve: land,
                  child: Icon(
                    i < shown ? Icons.person : Icons.person_outline,
                    size: 20,
                    color: i < shown ? t.route : t.lineStrong,
                  ),
                ),
              ),
          ],
        ),
      ),
      thumb: Text(
        '$value',
        textScaler: TextScaler.noScaling,
        style: context.text.titleMedium?.copyWith(
          color: Tokens.onAction,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}

/// Drive the car to the end to confirm. A tap drives it for you, so dragging is never
/// required and TalkBack sees an ordinary button.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.busyLabel,
    required this.onConfirm,
  });

  final String label;
  final String busyLabel;
  final Future<void> Function() onConfirm;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  double _share = 0;
  bool _held = false;
  bool _done = false;

  Future<void> _finish() async {
    if (_done) return;
    HapticFeedback.mediumImpact();
    final ride = _ms(context, 340);
    setState(() {
      _held = false;
      _share = 1;
      _done = true;
    });
    if (ride > Duration.zero) await Future<void>.delayed(ride);
    try {
      await widget.onConfirm();
    } finally {
      // Still here: it failed, or the list hasn't moved on yet.
      if (mounted) {
        setState(() {
          _done = false;
          _share = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final room = box.maxWidth - 56;
      final ride = _held ? Duration.zero : _ms(context, 340);
      return Semantics(
        button: true,
        enabled: !_done,
        label: _done ? widget.busyLabel : widget.label,
        excludeSemantics: true,
        onTap: _done ? null : _finish,
        child: GestureDetector(
          onTap: _finish,
          onHorizontalDragStart: _done
              ? null
              : (_) => setState(() => _held = true),
          onHorizontalDragUpdate: (d) {
            if (_held) {
              setState(() => _share = (_share + d.delta.dx / room).clamp(0, 1));
            }
          },
          onHorizontalDragEnd: (_) {
            if (!_held) return;
            if (_share > 0.8) {
              _finish();
            } else {
              setState(() {
                _held = false;
                _share = 0;
              });
            }
          },
          onHorizontalDragCancel: () {
            if (_held) setState(() => _held = false);
          },
          child: Container(
            height: 52,
            clipBehavior: Clip.antiAlias,
            decoration: const ShapeDecoration(
              color: Tokens.action,
              shape: StadiumBorder(),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                AnimatedContainer(
                  duration: ride,
                  curve: travel,
                  width: 56 + room * _share,
                  decoration: ShapeDecoration(
                    color: _share > 0.01
                        ? Tokens.mapRoute
                        : Tokens.mapRoute.withValues(alpha: 0),
                    shape: const StadiumBorder(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(58, 3, 34, 0),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _done ? widget.busyLabel : widget.label,
                        style: context.text.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: _done ? Tokens.onSign : Tokens.onAction,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 18,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      color: _done ? Tokens.onSign : Tokens.onAction,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: ride,
                  curve: travel,
                  left: 4 + room * _share,
                  child: Container(
                    width: 48,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const ShapeDecoration(
                      color: Tokens.onAction,
                      shape: StadiumBorder(),
                    ),
                    child: const CarTop(width: 34),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Today from midnight to midnight: the car is now, the squares are pickups.
class DayRail extends StatelessWidget {
  const DayRail({super.key, required this.pickups});

  final List<({DateTime at, String label, VoidCallback onTap})> pickups;

  static double _share(DateTime d) => (d.hour * 60 + d.minute) / 1440;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 48,
        child: LayoutBuilder(
          builder: (context, box) {
            final room = box.maxWidth - 48;
            double x(DateTime d) => 24 + room * _share(d);
            return Stack(
              children: [
                Center(
                  child: Container(
                    height: 12,
                    decoration: const ShapeDecoration(
                      gradient: dayGradient,
                      shape: StadiumBorder(),
                    ),
                  ),
                ),
                for (final p in pickups)
                  Positioned(
                    left: x(p.at) - 18,
                    top: 0,
                    bottom: 0,
                    width: 36,
                    child: Semantics(
                      button: true,
                      label: p.label,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: p.onTap,
                        child: Center(
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Tokens.action,
                              border: Border.all(
                                color: Tokens.onSign,
                                width: 3,
                              ),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 24, end: x(DateTime.now())),
                  duration: _ms(context, 1100),
                  curve: travel,
                  builder: (context, left, child) => Positioned(
                    left: left - 20,
                    top: 4,
                    child: IgnorePointer(child: child),
                  ),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.tokens.sign,
                      border: Border.all(color: Tokens.onSign, width: 3),
                    ),
                    child: const CarTop(width: 25),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      const _Hours(Tokens.onSign2),
    ],
  );
}
