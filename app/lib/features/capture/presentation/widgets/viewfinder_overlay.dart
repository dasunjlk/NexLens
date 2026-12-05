import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Corner-bracket reticle: clamp(min(w,h) * 0.4, 120, 280), centered.
class ViewfinderOverlay extends StatelessWidget {
  const ViewfinderOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side =
              (math.min(constraints.maxWidth, constraints.maxHeight) * 0.4)
                  .clamp(120.0, 280.0);

          return Center(
            child: CustomPaint(
              key: const Key('viewfinder-reticle'),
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
