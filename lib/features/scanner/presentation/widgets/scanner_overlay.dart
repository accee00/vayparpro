import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';

/// Translucent dark camera scrim with a horizontal barcode cutout window,
/// crisp corner brackets, and a smooth animated scan beam.
class ScannerOverlay extends StatefulWidget {
  const ScannerOverlay({
    super.key,
    required this.windowSize,
    this.isLocked = false,
  });

  final Size windowSize;
  final bool isLocked;

  @override
  State<ScannerOverlay> createState() => _ScannerOverlayState();
}

class _ScannerOverlayState extends State<ScannerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _laserController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1750),
  );

  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant ScannerOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLocked != widget.isLocked) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (_reduceMotion || widget.isLocked) {
      _laserController.stop();
      _laserController.value = 0.5;
    } else if (!_laserController.isAnimating) {
      _laserController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _laserController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.colors.cash;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _laserController,
        builder: (context, _) {
          final beamT = Curves.easeInOut.transform(_laserController.value);
          return CustomPaint(
            size: Size.infinite,
            painter: _ScannerOverlayPainter(
              windowSize: widget.windowSize,
              accentColor: accent,
              beamPosition: beamT,
              showBeam: !widget.isLocked,
            ),
          );
        },
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  _ScannerOverlayPainter({
    required this.windowSize,
    required this.accentColor,
    required this.beamPosition,
    required this.showBeam,
  });

  final Size windowSize;
  final Color accentColor;
  final double beamPosition;
  final bool showBeam;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.44);
    final cutout = Rect.fromCenter(
      center: center,
      width: windowSize.width,
      height: windowSize.height,
    );
    final rrect = RRect.fromRectAndRadius(cutout, const Radius.circular(8));

    // Dark scrim outside the barcode window.
    final overlayPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.58),
    );

    // Subtle crisp inner hairline frame.
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Signature corner brackets echoing _NavCornerTicks.
    const tickLen = 22.0;
    const stroke = 3.0;
    final bracketPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final l = cutout.left;
    final r = cutout.right;
    final t = cutout.top;
    final b = cutout.bottom;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(l, t + tickLen)
        ..lineTo(l, t)
        ..lineTo(l + tickLen, t),
      bracketPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(r - tickLen, t)
        ..lineTo(r, t)
        ..lineTo(r, t + tickLen),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(r, b - tickLen)
        ..lineTo(r, b)
        ..lineTo(r - tickLen, b),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(l + tickLen, b)
        ..lineTo(l, b)
        ..lineTo(l, b - tickLen),
      bracketPaint,
    );

    // Animated laser sweep inside the barcode window.
    if (showBeam) {
      final y = t + 14 + (cutout.height - 28) * beamPosition;
      final glowRect = Rect.fromLTRB(l + 14, y - 6, r - 14, y + 6);
      canvas.drawRect(
        glowRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accentColor.withValues(alpha: 0),
              accentColor.withValues(alpha: 0.28),
              accentColor.withValues(alpha: 0),
            ],
          ).createShader(glowRect),
      );
      canvas.drawLine(
        Offset(l + 14, y),
        Offset(r - 14, y),
        Paint()
          ..color = accentColor
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) {
    return oldDelegate.beamPosition != beamPosition ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.showBeam != showBeam ||
        oldDelegate.windowSize != windowSize;
  }
}
