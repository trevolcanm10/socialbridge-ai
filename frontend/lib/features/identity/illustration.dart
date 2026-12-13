import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

class WelcomeArt extends CustomPainter {
  const WelcomeArt();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final scale = math.min(size.width / 220, size.height / 148);
    canvas.scale(scale);
    canvas.translate(-110, -74);
    const lilac = Color(0xffb4a6ef);
    const gold = AppColors.planner;
    const sage = Color(0xffafc9bb);
    final brush = Paint();
    void oval(double x, double y, double w, double h, Color color) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        brush..color = color,
      );
    }

    void path(Path shape, Color color) =>
        canvas.drawPath(shape, brush..color = color);
    void sprig(double x, double y, double angle, Color color) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawLine(
        Offset.zero,
        const Offset(0, -68),
        brush
          ..color = color
          ..strokeWidth = 1,
      );
      for (var i = 0; i < 8; i++) {
        canvas.save();
        canvas.translate(0, -14 - i * 7);
        canvas.rotate(i.isEven ? .75 : -.75);
        oval(0, -8, 7, 19, color);
        canvas.restore();
      }
      canvas.restore();
    }

    sprig(65, 106, -.54, AppColors.inclusion);
    sprig(68, 104, .14, AppColors.primary);
    sprig(60, 110, -1.1, lilac);
    oval(123, 111, 139, 16, AppColors.inclusion);
    path(
      Path()
        ..moveTo(130, 93)
        ..quadraticBezierTo(121, 53, 147, 44)
        ..quadraticBezierTo(165, 37, 181, 80)
        ..quadraticBezierTo(192, 109, 162, 106)
        ..close(),
      gold,
    );
    oval(148, 34, 17, 20, gold);
    path(
      Path()
        ..moveTo(92, 105)
        ..quadraticBezierTo(72, 99, 91, 58)
        ..quadraticBezierTo(100, 33, 123, 36)
        ..lineTo(139, 49)
        ..lineTo(118, 77)
        ..quadraticBezierTo(142, 52, 152, 78)
        ..lineTo(165, 106)
        ..lineTo(146, 106)
        ..lineTo(133, 87)
        ..quadraticBezierTo(111, 112, 92, 105),
      lilac,
    );
    oval(126, 29, 18, 20, lilac);
    path(
      Path()
        ..moveTo(101, 52)
        ..quadraticBezierTo(126, 84, 158, 52)
        ..quadraticBezierTo(136, 92, 101, 60),
      AppColors.wellbeing,
    );
    path(
      Path()
        ..moveTo(151, 53)
        ..quadraticBezierTo(130, 67, 111, 42)
        ..quadraticBezierTo(141, 58, 151, 45),
      gold,
    );
    oval(75, 114, 47, 23, gold);
    oval(172, 111, 35, 14, sage);
    oval(133, 119, 49, 15, AppColors.wellbeingContainer);
    oval(102, 125, 39, 14, const Color(0xffdeced2));
  }

  @override
  bool shouldRepaint(WelcomeArt oldDelegate) => false;
}
