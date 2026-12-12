import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/models.dart';

String? samplePhoto(Garment garment) {
  if (garment.imagePath != null || garment.imageUrl != null) return null;
  for (final sample in sampleWardrobe) {
    if (sample.id == garment.id &&
        sample.category == garment.category &&
        sample.color == garment.color) {
      final name = garment.id.replaceFirst('sample-', '');
      final file = {'shirt': 'oxford', 'shoes': 'sneakers'}[name] ?? name;
      return 'assets/runtime/garment-$file.webp';
    }
  }
  return null;
}

/// Photograph when available, explicit illustration fallback otherwise.
class GarmentArt extends StatelessWidget {
  final Garment garment;
  final double? size;
  const GarmentArt(this.garment, {super.key, this.size});
  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${garment.name}, ${garment.color} ${garment.category}${garment.imageUrl != null
            ? ', photograph'
            : samplePhoto(garment) != null
            ? ', AI-generated sample photograph'
            : ', illustration'}',
    image: true,
    child: SizedBox(
      width: size,
      height: size,
      child: garment.imageUrl != null
          ? Image.network(
              garment.imageUrl!,
              fit: BoxFit.contain,
              errorBuilder: (_, error, stack) =>
                  CustomPaint(painter: _GarmentPainter(garment)),
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : const Center(child: CircularProgressIndicator()),
            )
          : samplePhoto(garment) != null
          ? Image.asset(samplePhoto(garment)!, fit: BoxFit.contain)
          : CustomPaint(painter: _GarmentPainter(garment)),
    ),
  );
}

class _GarmentPainter extends CustomPainter {
  final Garment garment;
  _GarmentPainter(this.garment);
  @override
  void paint(Canvas canvas, Size size) {
    final extent = math.min(size.width, size.height);
    canvas.translate((size.width - extent) / 2, (size.height - extent) / 2);
    canvas.scale(extent / 200);
    final color = garmentColor(garment.color);
    final shadow = Paint()
      ..color = const Color(0xFF261B36).withValues(alpha: .12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    canvas.drawOval(const Rect.fromLTWH(32, 174, 140, 12), shadow);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(color, Colors.white, .16)!,
          color,
          Color.lerp(color, Colors.black, .17)!,
        ],
      ).createShader(const Rect.fromLTWH(10, 10, 180, 180));
    final seam = Paint()
      ..color = Color.lerp(color, Colors.black, .25)!.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    final fine = Paint()
      ..color = Colors.white.withValues(alpha: .23)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final path = Path();
    if (garment.group == 'Bottoms') {
      path.moveTo(58, 22);
      path.lineTo(142, 22);
      path.lineTo(154, 177);
      path.lineTo(111, 177);
      path.lineTo(99, 76);
      path.lineTo(89, 177);
      path.lineTo(45, 177);
      path.close();
      canvas.drawPath(path, paint);
      canvas.drawPath(path, seam);
      canvas.drawLine(const Offset(58, 35), const Offset(142, 35), seam);
      canvas.drawPath(
        Path()
          ..moveTo(100, 35)
          ..lineTo(104, 65)
          ..lineTo(99, 76),
        seam,
      );
      canvas.drawPath(
        Path()
          ..moveTo(70, 36)
          ..quadraticBezierTo(73, 56, 55, 61),
        seam,
      );
      canvas.drawPath(
        Path()
          ..moveTo(130, 36)
          ..quadraticBezierTo(127, 56, 145, 61),
        seam,
      );
      canvas.drawLine(const Offset(69, 70), const Offset(61, 166), fine);
      canvas.drawLine(const Offset(125, 71), const Offset(136, 166), fine);
      canvas.drawCircle(
        const Offset(103, 29),
        2,
        seam..style = PaintingStyle.fill,
      );
    } else if (garment.group == 'Shoes') {
      for (var i = 0; i < 2; i++) {
        canvas.save();
        canvas.translate(i * 12.0 - 3, i * 48.0 + 38);
        canvas.rotate(-.12 + i * .17);
        final shoe = Path()
          ..moveTo(35, 43)
          ..lineTo(40, 7)
          ..quadraticBezierTo(57, 26, 75, 15)
          ..lineTo(110, 34)
          ..quadraticBezierTo(129, 44, 155, 47)
          ..quadraticBezierTo(178, 53, 173, 67)
          ..lineTo(34, 67)
          ..quadraticBezierTo(27, 54, 35, 43)
          ..close();
        canvas.drawPath(shoe, paint);
        canvas.drawPath(shoe, seam);
        canvas.drawPath(
          Path()
            ..moveTo(34, 60)
            ..quadraticBezierTo(97, 67, 173, 60),
          seam,
        );
        for (var j = 0; j < 4; j++) {
          canvas.drawLine(
            Offset(79 + j * 7, 28 + j * 4),
            Offset(72 + j * 7, 37 + j * 4),
            seam,
          );
        }
        canvas.drawPath(
          Path()
            ..moveTo(49, 32)
            ..lineTo(54, 52)
            ..lineTo(112, 54),
          fine,
        );
        canvas.restore();
      }
    } else if (garment.group == 'Accessories') {
      canvas.drawPath(
        Path()
          ..moveTo(71, 64)
          ..cubicTo(65, 6, 134, 6, 129, 64),
        seam..strokeWidth = 9,
      );
      final rect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(43, 57, 116, 108),
        const Radius.circular(16),
      );
      canvas.drawRRect(rect, paint);
      canvas.drawRRect(rect, seam..strokeWidth = 1);
      canvas.drawPath(
        Path()
          ..moveTo(45, 80)
          ..quadraticBezierTo(100, 118, 157, 80),
        seam,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(92, 91, 17, 20),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFD0AE66),
      );
      canvas.drawLine(const Offset(54, 102), const Offset(54, 148), fine);
    } else {
      final long = garment.category != 't-shirt' && garment.category != 'polo';
      path.moveTo(76, 23);
      path.lineTo(53, 32);
      path.lineTo(long ? 13 : 25, long ? 126 : 76);
      path.lineTo(long ? 41 : 51, long ? 135 : 89);
      path.lineTo(60, 67);
      path.lineTo(55, 174);
      path.quadraticBezierTo(100, 183, 145, 174);
      path.lineTo(140, 67);
      path.lineTo(long ? 159 : 149, long ? 135 : 89);
      path.lineTo(long ? 187 : 175, long ? 126 : 76);
      path.lineTo(147, 32);
      path.lineTo(123, 23);
      path.quadraticBezierTo(100, 42, 76, 23);
      path.close();
      canvas.drawPath(path, paint);
      canvas.drawPath(path, seam);
      if (garment.category == 'shirt' || garment.group == 'Layers') {
        canvas.drawPath(
          Path()
            ..moveTo(76, 23)
            ..lineTo(87, 54)
            ..lineTo(100, 39)
            ..lineTo(113, 54)
            ..lineTo(123, 23),
          seam,
        );
        canvas.drawLine(const Offset(100, 42), const Offset(100, 176), seam);
        for (var y = 64.0; y < 169; y += 19) {
          canvas.drawCircle(
            Offset(103, y),
            1.7,
            Paint()..color = const Color(0xFFEFEBE5),
          );
        }
        canvas.drawPath(
          Path()
            ..moveTo(116, 66)
            ..lineTo(133, 66)
            ..lineTo(132, 88)
            ..quadraticBezierTo(124, 95, 116, 88)
            ..close(),
          seam,
        );
      } else {
        canvas.drawPath(
          Path()
            ..moveTo(76, 25)
            ..quadraticBezierTo(100, 55, 123, 25),
          seam..strokeWidth = 3,
        );
        if (garment.category == 'sweater') {
          for (var x = 65.0; x < 140; x += 6) {
            canvas.drawLine(Offset(x, 161), Offset(x, 174), fine);
          }
        }
      }
      canvas.drawPath(
        Path()
          ..moveTo(69, 77)
          ..quadraticBezierTo(62, 113, 69, 152),
        fine,
      );
      canvas.drawPath(
        Path()
          ..moveTo(131, 102)
          ..quadraticBezierTo(140, 123, 131, 158),
        seam..strokeWidth = .7,
      );
      canvas.drawPath(
        Path()
          ..moveTo(59, 169)
          ..quadraticBezierTo(100, 177, 142, 169),
        seam,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GarmentPainter old) => old.garment != garment;
}

class BrandMark extends StatelessWidget {
  final double size;
  final Color? color;
  const BrandMark({super.key, this.size = 32, this.color});
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _Mark(color ?? Theme.of(context).colorScheme.primary),
  );
}

class _Mark extends CustomPainter {
  final Color color;
  _Mark(this.color);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 40);
    final p = Paint()
      ..color = color
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    c.drawPath(
      Path()
        ..moveTo(9, 32)
        ..lineTo(16, 8)
        ..quadraticBezierTo(18, 3, 24, 6)
        ..lineTo(33, 11)
        ..lineTo(21, 14)
        ..lineTo(30, 21)
        ..lineTo(14, 24),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _Mark old) => old.color != color;
}
