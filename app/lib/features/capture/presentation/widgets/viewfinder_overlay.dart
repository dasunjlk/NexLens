import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Corner-bracket framing guide sized from available space.
class ViewfinderOverlay extends StatelessWidget {
  /// Vertical alignment of the brackets within the preview (-1 top … 1 bottom).
  /// Use a slight negative value when controls sit along the bottom edge.
  final double alignmentY;

  const ViewfinderOverlay({super.key, this.alignmentY = 0});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side =
              (math.min(constraints.maxWidth, constraints.maxHeight) * 0.55)
                  .clamp(140.0, 320.0);

          return Align(
            alignment: Alignment(0, alignmentY),
            child: CustomPaint(
              size: Size(side, side),
              painter: CornerBracketPainter(),
            ),
          );
        },
      ),
    );
  }
}

class CornerBracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final cornerLength = (size.shortestSide * 0.15).clamp(24.0, 40.0);
    final radius = (size.shortestSide * 0.06).clamp(10.0, 16.0);

    final cornerPath = Path()
      ..moveTo(0, cornerLength)
      ..lineTo(0, radius)
      ..arcToPoint(Offset(radius, 0), radius: Radius.circular(radius))
      ..lineTo(cornerLength, 0);

    canvas.drawPath(cornerPath, paint);

    canvas.save();
    canvas.translate(size.width, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(cornerPath, paint);
    canvas.restore();

    canvas.save();
    canvas.translate(0, size.height);
    canvas.scale(1, -1);
    canvas.drawPath(cornerPath, paint);
    canvas.restore();

    canvas.save();
    canvas.translate(size.width, size.height);
    canvas.scale(-1, -1);
    canvas.drawPath(cornerPath, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
