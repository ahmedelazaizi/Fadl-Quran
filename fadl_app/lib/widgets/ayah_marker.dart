import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// The rosette that ends an ayah on a mushaf page, with the ayah number in
/// its centre. Drawn in code, so it never depends on a font glyph.
class AyahMarker extends StatelessWidget {
  const AyahMarker({
    super.key,
    required this.number,
    required this.fontSize,
    required this.gold,
    required this.fill,
    required this.numberColor,
    this.highlight,
  });

  /// The ayah number.
  final int number;

  /// Size of the page text the marker sits in; the marker scales with it.
  final double fontSize;
  final Color gold;
  final Color fill;
  final Color numberColor;

  /// Background shown while the ayah is selected.
  final Color? highlight;

  /// Width of a marker beside text of [fontSize].
  static double widthFor(double fontSize) => fontSize * 1.35;

  /// Line height at which the digits' ink is centred in the text box, when
  /// the leading is shared out proportionally: the mushaf font puts the
  /// baseline 2/3 of the way down a line and centres its digits 0.152 em
  /// above it, and 0.912 × (2/3 − 1/2) = 0.152. The theme's even leading
  /// would leave them near the bottom of the rosette at any line height.
  static const _digitLineHeight = 0.912;

  static const _digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  static String digits(int n) =>
      n.toString().split('').map((d) => _digits[int.parse(d)]).join();

  @override
  Widget build(BuildContext context) {
    final d = widthFor(fontSize);
    return SizedBox(
      width: d,
      height: d,
      child: CustomPaint(
        painter: _RosettePainter(gold: gold, fill: fill, highlight: highlight),
        child: Padding(
          padding: EdgeInsets.all(d * 0.2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              digits(number),
              textDirection: TextDirection.rtl,
              // The digits come from the mushaf font: Amiri Quran has none.
              style:
                  FadlFonts.mushaf(
                    size: d * 0.545,
                    color: numberColor,
                    height: _digitLineHeight,
                  ).copyWith(
                    leadingDistribution: TextLeadingDistribution.proportional,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RosettePainter extends CustomPainter {
  const _RosettePainter({
    required this.gold,
    required this.fill,
    required this.highlight,
  });

  final Color gold;
  final Color fill;
  final Color? highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.shortestSide;
    final centre = size.center(Offset.zero);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = gold
      ..strokeWidth = math.max(0.7, d * 0.04);
    if (highlight != null) {
      canvas.drawCircle(centre, d / 2, Paint()..color = highlight!);
    }
    // Twelve petals around the centre.
    const petals = 12;
    final petalRadius = d * 0.13;
    for (var i = 0; i < petals; i++) {
      final angle = i * 2 * math.pi / petals;
      final at = centre + Offset(math.cos(angle), math.sin(angle)) * (d * 0.36);
      canvas.drawCircle(at, petalRadius, Paint()..color = fill);
      canvas.drawCircle(at, petalRadius, stroke);
    }
    canvas.drawCircle(centre, d * 0.37, Paint()..color = fill);
    canvas.drawCircle(centre, d * 0.37, stroke);
    canvas.drawCircle(
      centre,
      d * 0.31,
      stroke..color = gold.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_RosettePainter oldDelegate) =>
      oldDelegate.gold != gold ||
      oldDelegate.fill != fill ||
      oldDelegate.highlight != highlight;
}
