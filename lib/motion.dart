import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'ui.dart';

class ScanLine extends StatelessWidget {
  const ScanLine({super.key});
  @override
  Widget build(BuildContext context) => Loop(
    seconds: 2,
    build: (t) => Transform.translate(
      offset: Offset(0, 100 * sin(t * 2 * pi)),
      child: Container(
        height: 3,
        color: sun,
        margin: const EdgeInsets.symmetric(horizontal: 24),
      ),
    ),
  );
}

class Loop extends StatefulWidget {
  final Widget Function(double) build;
  final int seconds;
  const Loop({super.key, required this.build, required this.seconds});
  @override
  State<Loop> createState() => _LoopState();
}

class _LoopState extends State<Loop> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.seconds),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.stop();
    } else if (!controller.isAnimating) {
      controller.repeat();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => widget.build(controller.value),
  );
}

class Simmer extends StatelessWidget {
  final bool ready;
  final String message;
  const Simmer({super.key, required this.ready, this.message = ''});
  @override
  Widget build(BuildContext context) {
    if (ready) {
      return col([
        gap(60),
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: motion(context) * 2,
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: circle('Check', null, color: lime, size: 100),
          ),
        ),
        Center(child: h('Votre semaine est prête !', 26)),
      ]);
    }
    return pot(context);
  }

  Widget pot(BuildContext context) => Loop(
    seconds: 4,
    build: (time) {
      final phase = (time * 4) % 1,
          impact = max(0.0, 1 - (phase - .72).abs() * 5);
      final index = (time * 4).floor();
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: 'Préparation du menu en cours',
            child: SizedBox.square(
              dimension: 240,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    bottom: 14,
                    child: Transform.scale(
                      scaleX: 1 + .07 * impact,
                      child: Container(
                        height: 11,
                        width: 132,
                        decoration: BoxDecoration(
                          color: ink.withValues(alpha: .09),
                          borderRadius: BorderRadius.circular(80),
                        ),
                      ),
                    ),
                  ),
                  CustomPaint(
                    size: const Size.square(240),
                    painter: _Steam(time, impact),
                  ),
                  if (phase < .74)
                    Transform.translate(
                      offset: Offset(
                        32 * sin(phase * pi + index),
                        -94 + 210 * phase * phase,
                      ),
                      child: Transform.rotate(
                        angle: phase * 1.7 - .7,
                        child: CustomPaint(
                          size: const Size.square(38),
                          painter: _Vegetable(index),
                        ),
                      ),
                    ),
                  Transform.translate(
                    offset: Offset(0, 48 + impact * 5),
                    child: Transform.scale(
                      scaleX: 1 + .06 * impact,
                      scaleY: 1 - .1 * impact,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 186,
                            height: 18,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: ink,
                            ),
                          ),
                          Container(
                            width: 144,
                            height: 87,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: green,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(10),
                                bottom: Radius.circular(44),
                              ),
                            ),
                            child: art('0b95f58895b81c8f', 66),
                          ),
                          Positioned(
                            top: 0,
                            child: Container(
                              width: 154,
                              height: 10,
                              decoration: BoxDecoration(
                                color: ink,
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          h('Ça mijote…', 32),
          gap(),
          swap(Text(message, textAlign: TextAlign.center), message),
        ],
      );
    },
  );
}

class _Vegetable extends CustomPainter {
  final int i;
  _Vegetable(this.i);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = [orange, red, sun, green][i];
    if (i == 0) {
      canvas.drawPath(
        Path()
          ..moveTo(5, 9)
          ..quadraticBezierTo(19, -2, 33, 9)
          ..lineTo(20, 38)
          ..close(),
        paint,
      );
    } else {
      canvas.drawOval(Rect.fromLTWH(3, 6, i == 3 ? 19 : 32, 30), paint);
    }
    paint.color = green;
    canvas.drawOval(const Rect.fromLTWH(16, 0, 16, 9), paint);
  }

  @override
  bool shouldRepaint(_Vegetable old) => i != old.i;
}

class _Steam extends CustomPainter {
  final double t, b;
  _Steam(this.t, this.b);
  @override
  void paint(Canvas c, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = green.withValues(alpha: .25);
    for (int i = 0; i < 3; i++) {
      final x = 76.0 + i * 42, y = 122 - ((t * 3 + i / 3) % 1) * 45;
      c.drawPath(
        Path()
          ..moveTo(x, y)
          ..cubicTo(x - 18, y - 22, x + 14, y - 25, x, y - 43),
        paint,
      );
    }
    for (int i = 0; i < 8; i++) {
      final x = 120 + cos(i * pi / 4) * (82 + 20 * b),
          y = 117 + sin(i * pi / 4) * (48 + 30 * b);
      paint.color = i.isEven ? sun : orange;
      final r = 2 + 5 * b;
      c.drawLine(Offset(x - r, y), Offset(x + r, y), paint);
      c.drawLine(Offset(x, y - r), Offset(x, y + r), paint);
    }
  }

  @override
  bool shouldRepaint(_Steam old) => true;
}

class Arrival extends StatelessWidget {
  final int index;
  final Widget child;
  const Arrival({super.key, required this.index, required this.child});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    curve: ease,
    duration: motion(context) * (index + 1),
    child: child,
    builder: (_, value, item) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 18 * (1 - value)),
        child: item,
      ),
    ),
  );
}
