import 'package:flutter/material.dart';
import 'rx_network_image.dart';
import 'rx_product_bottle.dart';

/// `#RRGGBB` -> Color, or null when the value is not a plain hex colour.
Color? parseBrandColor(String? hex) {
  if (hex == null) return null;
  final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(hex.trim());
  if (m == null) return null;
  return Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
}

/// Packaging type used by the generic fallback when a product has no image.
enum ProductKind { bottle, box, tube, sachet }

/// Generic product visual that works for any product.
///
/// - If [imageUrl] is set (a transparent PNG/WebP from the backend, such as the
///   product `boxImageUrl`), it is shown with a soft glow and ground shadow.
/// - Otherwise a tasteful fallback is drawn for [kind] (bottle, box, tube,
///   sachet) in [brandColor] with [name] on the label.
///
/// Real product shots replace the fallback automatically as soon as the
/// backend returns an image URL. No code change is needed per product.
class ProductVisual extends StatelessWidget {
  final String name;
  final String? subtitle;
  final String? imageUrl;
  final ProductKind kind;
  final Color brandColor;
  final double height;
  final double rotation;

  const ProductVisual({
    super.key,
    required this.name,
    this.subtitle,
    this.imageUrl,
    this.kind = ProductKind.bottle,
    this.brandColor = const Color(0xFF005CA8),
    this.height = 150,
    this.rotation = 0,
  });

  static ProductKind parseKind(String? kind) {
    switch (kind?.trim().toLowerCase()) {
      case 'box':
        return ProductKind.box;
      case 'tube':
        return ProductKind.tube;
      case 'sachet':
        return ProductKind.sachet;
      default:
        return ProductKind.bottle;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;
    final Widget art = hasImage
        ? SizedBox(
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: RxNetworkImage(
                imageUrl: imageUrl,
                height: height,
                fit: BoxFit.contain,
                fallbackColor: Colors.white,
                fallbackBackground: Colors.transparent,
              ),
            ),
          )
        : switch (kind) {
            ProductKind.bottle => RxProductBottle(
                height: height, name: name, subtitle: subtitle ?? '', brandColor: brandColor),
            ProductKind.box => _Painted(height: height, ratio: 0.8, painter: _BoxPainter(name, subtitle ?? '', brandColor)),
            ProductKind.tube => _Painted(height: height, ratio: 0.5, painter: _TubePainter(name, brandColor)),
            ProductKind.sachet => _Painted(height: height, ratio: 0.7, painter: _SachetPainter(name, brandColor)),
          };
    return ExcludeSemantics(
      child: Transform.rotate(angle: rotation, child: art),
    );
  }
}

class _Painted extends StatelessWidget {
  final double height;
  final double ratio;
  final CustomPainter painter;
  const _Painted({required this.height, required this.ratio, required this.painter});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(height * ratio, height), painter: painter);
}

void _shadow(Canvas c, Size s) => c.drawOval(
      Rect.fromLTWH(s.width * .12, s.height * .93, s.width * .76, s.height * .06),
      Paint()
        ..color = const Color(0xFF00203F).withValues(alpha: .35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

void _label(Canvas c, String t, Offset center, double w, double fs, Color col) {
  final tp = TextPainter(
    text: TextSpan(text: t, style: TextStyle(fontSize: fs, fontWeight: FontWeight.w700, color: col, height: 1)),
    textDirection: TextDirection.ltr,
    maxLines: 2,
    ellipsis: '…',
    textAlign: TextAlign.center,
  )..layout(maxWidth: w);
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

Shader _g(Rect r, List<Color> c, [Alignment b = Alignment.centerLeft, Alignment e = Alignment.centerRight]) =>
    LinearGradient(begin: b, end: e, colors: c).createShader(r);

class _BoxPainter extends CustomPainter {
  final String name, sub;
  final Color brand;
  _BoxPainter(this.name, this.sub, this.brand);
  @override
  void paint(Canvas c, Size s) {
    _shadow(c, s);
    final d = Color.lerp(brand, Colors.black, .45)!, l = Color.lerp(brand, Colors.white, .4)!;
    final w = s.width, h = s.height * .92;
    final front = Rect.fromLTWH(0, h * .06, w * .78, h * .94);
    c.drawRRect(RRect.fromRectAndRadius(front, const Radius.circular(4)), Paint()..shader = _g(front, [d, brand, l, brand]));
    final side = Path()
      ..moveTo(w * .78, h * .06)..lineTo(w, 0)..lineTo(w, h * .94)..lineTo(w * .78, h)..close();
    c.drawPath(side, Paint()..color = d);
    final top = Path()
      ..moveTo(0, h * .06)..lineTo(w * .22, 0)..lineTo(w, 0)..lineTo(w * .78, h * .06)..close();
    c.drawPath(top, Paint()..color = l.withValues(alpha: .9));
    final band = Rect.fromLTWH(0, h * .42, w * .78, h * .26);
    c.drawRect(band, Paint()..color = Colors.white.withValues(alpha: .92));
    _label(c, name, band.center, w * .66, w * .1, d);
    c.drawRect(Rect.fromLTWH(0, h * .72, w * .78, 3), Paint()..color = const Color(0xFFE62134));
    c.drawRect(Rect.fromLTWH(w * .06, h * .1, 5, h * .84), Paint()..color = Colors.white.withValues(alpha: .25));
  }
  @override
  bool shouldRepaint(covariant _BoxPainter o) => o.name != name || o.brand != brand || o.sub != sub;
}

class _TubePainter extends CustomPainter {
  final String name;
  final Color brand;
  _TubePainter(this.name, this.brand);
  @override
  void paint(Canvas c, Size s) {
    _shadow(c, s);
    final d = Color.lerp(brand, Colors.black, .45)!, l = Color.lerp(brand, Colors.white, .4)!;
    final w = s.width, h = s.height * .92;
    final body = Path()
      ..moveTo(w * .32, h * .2)
      ..cubicTo(w * .1, h * .24, w * .08, h * .3, w * .08, h * .38)
      ..lineTo(w * .08, h * .94)
      ..lineTo(w * .92, h * .94)
      ..lineTo(w * .92, h * .38)
      ..cubicTo(w * .92, h * .3, w * .9, h * .24, w * .68, h * .2)
      ..close();
    c.drawPath(body, Paint()..shader = _g(body.getBounds(), [d, brand, l, brand, d]));
    final cap = RRect.fromRectAndRadius(Rect.fromLTWH(w * .32, 0, w * .36, h * .21), const Radius.circular(5));
    c.drawRRect(cap, Paint()..shader = _g(cap.outerRect, const [Color(0xFFDCE6EF), Colors.white, Color(0xFFB8CBDC)]));
    c.drawRect(Rect.fromLTWH(w * .08, h * .93, w * .84, h * .05), Paint()..color = d);
    for (var i = 0; i < 6; i++) {
      c.drawLine(Offset(w * .1, h * .94 + i * 1.2), Offset(w * .9, h * .94 + i * 1.2), Paint()..color = Colors.white.withValues(alpha: .25));
    }
    _label(c, name, Offset(w * .5, h * .62), w * .7, w * .17, Colors.white);
    c.drawLine(Offset(w * .2, h * .4), Offset(w * .2, h * .88),
        Paint()..strokeWidth = 5..strokeCap = StrokeCap.round..color = Colors.white.withValues(alpha: .4));
  }
  @override
  bool shouldRepaint(covariant _TubePainter o) => o.name != name || o.brand != brand;
}

class _SachetPainter extends CustomPainter {
  final String name;
  final Color brand;
  _SachetPainter(this.name, this.brand);
  @override
  void paint(Canvas c, Size s) {
    _shadow(c, s);
    final d = Color.lerp(brand, Colors.black, .45)!, l = Color.lerp(brand, Colors.white, .4)!;
    final w = s.width, h = s.height * .92;
    final r = Rect.fromLTWH(w * .06, 0, w * .88, h);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(5)), Paint()..shader = _g(r, [d, brand, l, brand], Alignment.topLeft, Alignment.bottomRight));
    final seal = Paint()..color = Colors.white.withValues(alpha: .35);
    for (var i = 0; i < 5; i++) {
      c.drawLine(Offset(w * .1, 3.0 + i * 2.2), Offset(w * .9, 3.0 + i * 2.2), seal..strokeWidth = 1);
      c.drawLine(Offset(w * .1, h - 3.0 - i * 2.2), Offset(w * .9, h - 3.0 - i * 2.2), seal);
    }
    _label(c, name, Offset(w * .5, h * .5), w * .7, w * .14, Colors.white);
  }
  @override
  bool shouldRepaint(covariant _SachetPainter o) => o.name != name || o.brand != brand;
}
