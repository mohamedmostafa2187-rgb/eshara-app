import 'package:flutter/material.dart';
import '../core/theme/eshara_theme.dart';

class EsharaLogo extends StatelessWidget {
  final double size;
  const EsharaLogo({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            EsharaColors.skyBlue.withValues(alpha: 0.25),
            EsharaColors.cardNavy,
          ],
        ),
        border: Border.all(color: EsharaColors.skyBlue.withValues(alpha: 0.55), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: EsharaColors.skyBlue.withValues(alpha: 0.22),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: CustomPaint(
        painter: _EsharaEyePainter(),
      ),
    );
  }
}

class _EsharaEyePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final w = size.width;
    final h = size.height;

    final framePaint = Paint()
      ..color = EsharaColors.skyBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(w * 0.18, center.dy)
      ..quadraticBezierTo(center.dx, h * 0.22, w * 0.82, center.dy)
      ..quadraticBezierTo(center.dx, h * 0.78, w * 0.18, center.dy);

    canvas.drawPath(path, framePaint);

    final irisPaint = Paint()
      ..color = EsharaColors.cyanGlow.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045;
    canvas.drawCircle(center, w * 0.15, irisPaint);

    final pupilPaint = Paint()
      ..color = EsharaColors.coolWhite
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, w * 0.06, pupilPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
