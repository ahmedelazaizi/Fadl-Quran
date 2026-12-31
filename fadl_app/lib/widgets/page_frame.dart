import 'package:flutter/material.dart';

import 'surah_banner.dart';

/// A fine double gold border with a small star in each corner, drawn over a
/// mushaf page. It sits in the page's outer margin, clear of the text.
class PageBorderPainter extends CustomPainter {
  const PageBorderPainter({required this.gold});

  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Paint()
      ..style = PaintingStyle.stroke
      ..color = gold.withValues(alpha: 0.75)
      ..strokeWidth = 1.2;
    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..color = gold.withValues(alpha: 0.4)
      ..strokeWidth = 0.6;
    const margin = 2.0;
    const gap = 3.5;
    final outerRect = Rect.fromLTWH(
      margin,
      margin,
      size.width - margin * 2,
      size.height - margin * 2,
    );
    canvas.drawRect(outerRect, outer);
    canvas.drawRect(outerRect.deflate(gap), inner);
    for (final corner in [
      outerRect.topLeft,
      outerRect.topRight,
      outerRect.bottomLeft,
      outerRect.bottomRight,
    ]) {
      final star = SurahBannerPainter.star(corner, 5);
      canvas.drawPath(star, Paint()..color = gold.withValues(alpha: 0.9));
    }
  }

  @override
  bool shouldRepaint(PageBorderPainter oldDelegate) => oldDelegate.gold != gold;
}

/// The page number inside a small eight-pointed star medallion.
class PageNumberBadge extends StatelessWidget {
  const PageNumberBadge({
    super.key,
    required this.label,
    required this.gold,
    required this.fill,
    required this.style,
    this.size = 26,
  });

  final String label;
  final Color gold;
  final Color fill;
  final TextStyle style;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // Room for a three-digit number between the two stars.
      width: size * 3,
      height: size,
      child: CustomPaint(
        painter: _BadgePainter(gold: gold, fill: fill),
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: size),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: style, maxLines: 1),
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgePainter extends CustomPainter {
  const _BadgePainter({required this.gold, required this.fill});

  final Color gold;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = gold
      ..strokeWidth = 1;
    // A rounded plaque with a star at each end.
    final plaque = RRect.fromRectAndRadius(
      Rect.fromLTWH(h * 0.45, h * 0.12, size.width - h * 0.9, h * 0.76),
      Radius.circular(h * 0.25),
    );
    canvas.drawRRect(plaque, Paint()..color = fill);
    canvas.drawRRect(plaque, line);
    for (final cx in <double>[h * 0.5, size.width - h * 0.5]) {
      final centre = Offset(cx, h / 2);
      final star = SurahBannerPainter.star(centre, h * 0.46);
      canvas.drawPath(star, Paint()..color = fill);
      canvas.drawPath(star, line);
      canvas.drawCircle(centre, h * 0.1, Paint()..color = gold);
    }
  }

  @override
  bool shouldRepaint(_BadgePainter oldDelegate) =>
      oldDelegate.gold != gold || oldDelegate.fill != fill;
}
