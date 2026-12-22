import 'package:material_ui/material_ui.dart';

/// Subtle engineered dot-matrix background for hero showcase frames.
class DotGridPainter extends CustomPainter {
  const DotGridPainter({
    required this.dotColor,
    this.spacing = 18,
    this.radius = 1.0,
  });

  final Color dotColor;
  final double spacing;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = dotColor;
    for (double y = spacing / 2; y < size.height; y += spacing) {
      for (double x = spacing / 2; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DotGridPainter oldDelegate) =>
      oldDelegate.dotColor != dotColor ||
      oldDelegate.spacing != spacing ||
      oldDelegate.radius != radius;
}
