import 'dart:math';

import 'package:flutter/widgets.dart';

/// The turning arc shown while a shader loads. Drawn here so that the package
/// doesn't depend on a design library.
class OrbSpinner extends StatefulWidget {
  final Color color;

  const OrbSpinner({super.key, required this.color});

  @override
  State<OrbSpinner> createState() => _OrbSpinnerState();
}

class _OrbSpinnerState extends State<OrbSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(vsync: this, duration: const Duration(seconds: 1))
    ..repeat();

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: RotationTransition(
        turns: _turn,
        child: CustomPaint(size: const Size.square(32), painter: _ArcPainter(widget.color)),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final Color color;

  const _ArcPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc((Offset.zero & size).deflate(1.0), 0, pi * 1.5, false, paint);
  }

  @override
  bool shouldRepaint(covariant _ArcPainter oldDelegate) => oldDelegate.color != color;
}
