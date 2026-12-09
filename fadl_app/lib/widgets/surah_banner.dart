import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The ornamental banner that carries a surah's name: a green band with a
/// gold lattice of eight-pointed stars, a light inner panel for the title and
/// a star medallion at each end. Drawn entirely in code, so it scales to any
/// width and costs no image assets.
class SurahBanner extends StatelessWidget {
  const SurahBanner({
    super.key,
    required this.height,
    required this.green,
    required this.gold,
    required this.panel,
    required this.child,
  });

  final double height;
  final Color green;
  final Color gold;
  final Color panel;

  /// The title, laid out inside the inner panel.
  final Widget child;

  /// Width the medallions take at each end, for a banner of [height].
  static double endWidth(double height) => height * 0.95;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: SurahBannerPainter(green: green, gold: gold, panel: panel),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: endWidth(height) + 4,
            vertical: height * 0.2,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class SurahBannerPainter extends CustomPainter {
  const SurahBannerPainter({
    required this.green,
    required this.gold,
    required this.panel,
  });

  final Color green;
  final Color gold;
  final Color panel;

  /// An eight-pointed star of outer radius [radius] centred on [center].
  static Path star(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final r = i.isEven ? radius : radius * 0.62;
      final angle = -math.pi / 2 + i * math.pi / 8;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * r;
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = gold
      ..strokeWidth = math.max(0.8, h * 0.028);
    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..color = gold.withValues(alpha: 0.5)
      ..strokeWidth = math.max(0.5, h * 0.016);

    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(h * 0.2),
    );
    canvas.drawRRect(outer, Paint()..color = green);

    // Lattice of small stars over the green band.
    canvas.save();
    canvas.clipRRect(outer);
    final step = h * 0.5;
    final radius = step * 0.42;
    var row = 0;
    for (var y = step / 2; y < h + step; y += step, row++) {
      for (
        var x = (row.isEven ? 0.0 : step / 2) + step / 2;
        x < w + step;
        x += step
      ) {
        canvas.drawPath(star(Offset(x, y), radius), thin);
      }
    }
    canvas.restore();

    // Gold frame: an outer rule and a fine inner one.
    canvas.drawRRect(outer.deflate(line.strokeWidth / 2), line);
    canvas.drawRRect(outer.deflate(h * 0.09), thin);

    // Light panel for the title.
    final end = SurahBanner.endWidth(h);
    final inner = RRect.fromRectAndRadius(
      Rect.fromLTRB(end, h * 0.17, w - end, h * 0.83),
      Radius.circular(h * 0.14),
    );
    canvas.drawRRect(inner, Paint()..color = panel);
    canvas.drawRRect(inner, line);

    // A medallion at each end.
    for (final cx in <double>[h * 0.5, w - h * 0.5]) {
      final centre = Offset(cx, h / 2);
      canvas.drawCircle(centre, h * 0.36, Paint()..color = panel);
      canvas.drawCircle(centre, h * 0.36, line);
      final badge = star(centre, h * 0.29);
      canvas.drawPath(badge, Paint()..color = gold.withValues(alpha: 0.28));
      canvas.drawPath(badge, line);
      canvas.drawCircle(centre, h * 0.09, Paint()..color = green);
      canvas.drawCircle(centre, h * 0.09, thin);
    }
  }

  @override
  bool shouldRepaint(SurahBannerPainter oldDelegate) =>
      oldDelegate.green != green ||
      oldDelegate.gold != gold ||
      oldDelegate.panel != panel;
}
