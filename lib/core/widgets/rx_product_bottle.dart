import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Bottle fallback for [ProductVisual]. Placeholder product visual: a glass dropper bottle with a ribbed blue cap,
/// liquid level, blue label with a drop mark, highlights and a soft shadow.
///
/// Drawn in code so it needs no asset. Replace with real approved product shots
/// when the team provides them.
class RxProductBottle extends StatelessWidget {
  final double height;
  final double rotation; // radians
  final String name;
  final String subtitle;
  final bool showShadow;
  final Color brandColor;

  const RxProductBottle({
    this.brandColor = const Color(0xFF005CA8),
    super.key,
    this.height = 160,
    this.rotation = 0,
    this.name = 'Rohto',
    this.subtitle = 'DRY AID',
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final width = height * 200 / 340;
    return ExcludeSemantics(
      child: Transform.rotate(
        angle: rotation,
        child: CustomPaint(
          size: Size(width, height),
          painter: _BottlePainter(name: name, subtitle: subtitle, showShadow: showShadow, brand: brandColor),
        ),
      ),
    );
  }
}

class _BottlePainter extends CustomPainter {
  final String name;
  final String subtitle;
  final bool showShadow;
  final Color brand;
  const _BottlePainter({required this.name, required this.subtitle, required this.showShadow, required this.brand});
  Color get _d => Color.lerp(brand, Colors.black, .45)!;
  Color get _l => Color.lerp(brand, Colors.white, .4)!;

  static LinearGradient _h(List<Color> c, List<double> s) =>
      LinearGradient(colors: c, stops: s);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 200;
    canvas.save();
    canvas.scale(k);
    const full = Rect.fromLTWH(0, 0, 200, 340);

    if (showShadow) {
      canvas.drawOval(
        const Rect.fromLTWH(30, 313, 140, 18),
        Paint()
          ..color = const Color(0xFF00203F).withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    Paint grad(List<Color> c, List<double> s, Rect r) =>
        Paint()..shader = _h(c, s).createShader(r);

    // Dropper tip + neck.
    final tip = grad(const [Color(0xFFDFE9F2), Colors.white, Color(0xFFB8CBDC)], const [0, .5, 1], full);
    canvas.drawPath(
      Path()..moveTo(88, 40)..lineTo(112, 40)..lineTo(110, 64)..lineTo(90, 64)..close(), tip);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(84, 62, 32, 14), const Radius.circular(3)), tip);

    // Cap.
    const capRect = Rect.fromLTWH(70, 6, 60, 64);
    final cap = Path()
      ..moveTo(72, 14)
      ..quadraticBezierTo(72, 6, 80, 6)
      ..lineTo(120, 6)
      ..quadraticBezierTo(128, 6, 128, 14)
      ..lineTo(130, 64)
      ..quadraticBezierTo(130, 70, 124, 70)
      ..lineTo(76, 70)
      ..quadraticBezierTo(70, 70, 70, 64)
      ..close();
    canvas.drawPath(cap, grad([_d, _l, brand, _d], const [0, .3, .55, 1], capRect));
    final rib = Paint()..color = Colors.white.withValues(alpha: .14)..strokeWidth = 1.4;
    for (final x in <double>[80, 88, 96, 104, 112, 120]) {
      canvas.drawLine(Offset(x, 12), Offset(x, 66), rib);
    }
    canvas.drawPath(
      Path()..moveTo(76, 12)..lineTo(84, 10)..lineTo(83, 66)..lineTo(77, 66)..close(),
      Paint()..color = Colors.white.withValues(alpha: .22));
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(68, 68, 64, 9), const Radius.circular(3)), Paint()..color = _d);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(68, 68, 64, 3), const Radius.circular(1.5)), Paint()..color = Colors.white.withValues(alpha: .25));

    // Glass body.
    final body = Path()
      ..moveTo(82, 77)..lineTo(118, 77)
      ..quadraticBezierTo(124, 88, 148, 104)
      ..quadraticBezierTo(152, 108, 152, 118)
      ..lineTo(152, 296)
      ..quadraticBezierTo(152, 318, 128, 320)
      ..lineTo(72, 320)
      ..quadraticBezierTo(48, 318, 48, 296)
      ..lineTo(48, 118)
      ..quadraticBezierTo(48, 108, 52, 104)
      ..quadraticBezierTo(76, 88, 82, 77)
      ..close();
    final bodyRect = body.getBounds();
    canvas.drawPath(body, grad(const [Color(0xFFCFE6F7), Color(0xFFF6FBFF), Color(0xFFE3F0FA), Color(0xFFA9CDEA), Color(0xFF7FB3DE)], const [0, .18, .5, .85, 1], bodyRect));

    canvas.save();
    canvas.clipPath(body);
    final liquid = Path()
      ..moveTo(40, 150)..quadraticBezierTo(100, 158, 160, 150)..lineTo(160, 330)..lineTo(40, 330)..close();
    canvas.drawPath(liquid, grad(const [Color(0xCC7CC0F0), Color(0xCCBFE3FA), Color(0xCC4B9CDC)], const [0, .45, 1], bodyRect));
    canvas.drawPath(
      Path()..moveTo(40, 150)..quadraticBezierTo(100, 158, 160, 150),
      Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white.withValues(alpha: .7));

    // Label.
    final label = Path()
      ..moveTo(48, 176)..quadraticBezierTo(100, 188, 152, 176)
      ..lineTo(152, 280)..quadraticBezierTo(100, 292, 48, 280)..close();
    canvas.drawPath(label, grad([_d, brand, _d], const [0, .35, 1], bodyRect));
    canvas.restore();

    canvas.drawPath(body, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = const Color(0xFF8DB9DC));

    // Drop mark.
    final drop = Path()
      ..moveTo(100, 192)
      ..cubicTo(108, 204, 114, 212, 114, 220)
      ..arcToPoint(const Offset(86, 220), radius: const Radius.circular(14), clockwise: true)
      ..cubicTo(86, 212, 92, 204, 100, 192)
      ..close();
    canvas.drawPath(drop, Paint()..color = Colors.white);
    canvas.drawArc(const Rect.fromLTWH(89, 214, 12, 12), math.pi * .4, math.pi * .7, false,
        Paint()..style = PaintingStyle.stroke..strokeWidth = 2.2..strokeCap = StrokeCap.round..color = _l);

    void text(String t, double y, double fs, FontWeight w, Color c, double ls) {
      final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(fontSize: fs, fontWeight: w, color: c, letterSpacing: ls, height: 1)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(100 - tp.width / 2, y));
    }
    text(name, 238, 15, FontWeight.w700, Colors.white, -.3);
    text(subtitle, 258, 9.5, FontWeight.w500, const Color(0xFFCFE5F7), 1.4);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(76, 274, 48, 2), const Radius.circular(1)), Paint()..color = const Color(0xFFE62134));

    // Highlights.
    canvas.drawLine(const Offset(60, 120), const Offset(60, 290),
        Paint()..strokeWidth = 7..strokeCap = StrokeCap.round..color = Colors.white.withValues(alpha: .7));
    canvas.drawLine(const Offset(140, 130), const Offset(140, 280),
        Paint()..strokeWidth = 2.5..strokeCap = StrokeCap.round..color = Colors.white.withValues(alpha: .35));
    canvas.drawPath(Path()..moveTo(68, 98)..quadraticBezierTo(80, 90, 90, 84),
        Paint()..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round..color = Colors.white.withValues(alpha: .6));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BottlePainter o) =>
      o.name != name || o.subtitle != subtitle || o.showShadow != showShadow || o.brand != brand;
}
