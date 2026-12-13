import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/style_signature.dart';

class SignatureArt extends StatelessWidget {
  final StyleSignature signature;
  final double size;
  const SignatureArt(this.signature, {super.key, this.size = 240});
  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label:
        '2D Style Signature: ${signature.monogram}, ${signature.frame} frame, ${signature.symbol} symbol',
    child: CustomPaint(
      size: Size.square(size),
      painter: SignaturePainter(signature),
    ),
  );
}

class SignaturePainter extends CustomPainter {
  final StyleSignature signature;
  const SignaturePainter(this.signature);
  @override
  void paint(Canvas canvas, Size size) {
    final d = signature;
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    if (!d.transparent)
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 100, 100),
        Paint()..color = const Color(0xFFF4EDE1),
      );
    canvas.translate(50, 50);
    canvas.rotate(d.rotation * math.pi / 180);
    canvas.scale(.8);
    canvas.translate(-50, -50);
    final border = Paint()
      ..color = Color(d.ink)
      ..strokeWidth = d.weight
      ..style = PaintingStyle.stroke;
    switch (d.frame) {
      case 'Halo':
        canvas.drawCircle(const Offset(50, 50), 43, border);
      case 'Seal':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(7, 7, 86, 86),
            const Radius.circular(15),
          ),
          border,
        );
      case 'Diamond':
        canvas.drawPath(
          Path()
            ..moveTo(50, 5)
            ..lineTo(95, 50)
            ..lineTo(50, 95)
            ..lineTo(5, 50)
            ..close(),
          border,
        );
    }
    final points = d.symbolPoints;
    if (points.isNotEmpty) {
      final path = Path()..moveTo(points.first[0], points.first[1]);
      for (final point in points.skip(1)) {
        path.lineTo(point[0], point[1]);
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()..color = Color(d.accent).withValues(alpha: .24),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = Color(d.accent)
          ..strokeWidth = d.weight
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }
    final text = TextPainter(
      text: TextSpan(
        text: d.monogram,
        style: TextStyle(fontFamily: d.font, fontSize: 24, color: Color(d.ink)),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    final baseline =
        text.computeLineMetrics().firstOrNull?.baseline ?? text.height * .8;
    canvas.save();
    canvas.translate(50, 72);
    final factor = text.width > 74 ? 74 / text.width : 1.0;
    canvas.scale(factor);
    text.paint(canvas, Offset(-text.width / 2, -baseline));
    canvas.restore();
    text.dispose();
    canvas.restore();
  }

  @override
  bool shouldRepaint(SignaturePainter oldDelegate) =>
      oldDelegate.signature != signature;
}
