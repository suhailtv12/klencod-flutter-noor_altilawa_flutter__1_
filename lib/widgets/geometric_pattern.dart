import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Paints a subtle Islamic geometric 8-point star lattice background.
class GeometricPatternPainter extends CustomPainter {
  final Color color;
  final double cellSize;

  const GeometricPatternPainter({
    required this.color,
    this.cellSize = 54,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    final cols = (size.width / cellSize).ceil() + 1;
    final rows = (size.height / cellSize).ceil() + 1;
    final r = cellSize * 0.36;

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final cx = col * cellSize + (row.isOdd ? cellSize * 0.5 : 0);
        final cy = row * cellSize;
        _drawOctagram(canvas, Offset(cx, cy), r, paint);
      }
    }
  }

  void _drawOctagram(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    const points = 8;
    for (var i = 0; i < points * 2; i++) {
      final angle = (i * math.pi) / points - math.pi / 2;
      final rad = i.isEven ? radius : radius * 0.52;
      final x = center.dx + math.cos(angle) * rad;
      final y = center.dy + math.sin(angle) * rad;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant GeometricPatternPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.cellSize != cellSize;
}

/// Ornamental Islamic octagonal badge displaying a Surah number.
class SurahNumberBadge extends StatelessWidget {
  final int number;
  final bool isPlaying;
  final Color accentColor;
  final double size;

  const SurahNumberBadge({
    super.key,
    required this.number,
    this.isPlaying = false,
    required this.accentColor,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OctagonBadgePainter(
          strokeColor: accentColor,
          fillColor: isPlaying
              ? accentColor.withValues(alpha: 0.22)
              : accentColor.withValues(alpha: 0.09),
        ),
        child: Center(
          child: Text(
            '$number',
            style: TextStyle(
              fontSize: size * 0.31,
              fontWeight: FontWeight.w800,
              color: accentColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _OctagonBadgePainter extends CustomPainter {
  final Color strokeColor;
  final Color fillColor;

  _OctagonBadgePainter({required this.strokeColor, required this.fillColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.46;

    Path buildStar(double rotation) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final angle = rotation + i * math.pi / 2;
        final p = Offset(
          center.dx + math.cos(angle) * radius,
          center.dy + math.sin(angle) * radius,
        );
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      return path;
    }

    final fillPaint = Paint()..color = fillColor;
    final strokePaint = Paint()
      ..color = strokeColor.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    final sq1 = buildStar(0);
    final sq2 = buildStar(math.pi / 4);
    canvas.drawPath(sq1, fillPaint);
    canvas.drawPath(sq2, fillPaint);
    canvas.drawPath(sq1, strokePaint);
    canvas.drawPath(sq2, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _OctagonBadgePainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor || oldDelegate.fillColor != fillColor;
}
