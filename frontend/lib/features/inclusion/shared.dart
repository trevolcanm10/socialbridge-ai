import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';

const gap = SizedBox(height: 12);
const space = SizedBox(height: 22);
const mint = AppColors.inclusion;

Widget heading(BuildContext context, String text, {bool small = false}) =>
    Semantics(
      header: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.displaySmall!.copyWith(
          fontSize: small ? 23 : 32,
          height: 1.12,
        ),
      ),
    );

Widget panel(
  List<Widget> children, {
  Color color = Colors.white,
  VoidCallback? onTap,
  double padding = 18,
}) => Card(
  margin: EdgeInsets.zero,
  color: color,
  clipBehavior: Clip.antiAlias,
  shape: RoundedRectangleBorder(
    side: const BorderSide(color: Color(0xffedeae7)),
    borderRadius: BorderRadius.circular(24),
  ),
  child: InkWell(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  ),
);

Widget pill(String text, {IconData? icon}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
  decoration: BoxDecoration(
    color: mint,
    borderRadius: BorderRadius.circular(22),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[Icon(icon, size: 17), const SizedBox(width: 6)],
      Flexible(
        child: Text(
          text,
          style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
        ),
      ),
    ],
  ),
);

Widget primary(String label, VoidCallback? action) => FilledButton(
  onPressed: action,
  style: FilledButton.styleFrom(
    minimumSize: const Size(48, 52),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    textStyle: const TextStyle(
      fontFamily: 'Inter',
      fontWeight: FontWeight.w600,
      fontSize: 15,
    ),
  ),
  child: Text(label, textAlign: TextAlign.center),
);

Widget top(
  BuildContext context,
  Widget trailing, {
  String back = '/inclusion',
}) => Row(
  children: [
    IconButton.filled(
      tooltip: 'Back',
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
      ),
      onPressed: () => context.go(back),
      icon: const Icon(Icons.arrow_back),
    ),
    const SizedBox(width: 10),
    Expanded(
      child: Align(alignment: Alignment.centerRight, child: trailing),
    ),
  ],
);

Widget notice(String text, {bool error = false}) => Semantics(
  liveRegion: true,
  child: panel([
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(error ? Icons.error_outline : Icons.lock_outline, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: AppColors.textPrimary),
          ),
        ),
      ],
    ),
  ], color: error ? AppColors.errorContainer : AppColors.planner),
);

class BridgeArt extends CustomPainter {
  const BridgeArt();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 310, size.height / 145);
    final brush = Paint();
    void oval(double x, double y, double w, double h, Color color) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        brush..color = color,
      );
    }

    oval(138, 87, 280, 166, const Color(0xfff5f3e9));
    void arch(double x, double y, double width, Color color) {
      canvas.drawPath(
        Path()
          ..moveTo(x, 150)
          ..lineTo(x, y + 40)
          ..cubicTo(x, y - 22, x + width, y - 22, x + width, y + 40)
          ..lineTo(x + width, 150)
          ..lineTo(x + width - 18, 150)
          ..lineTo(x + width - 18, y + 44)
          ..cubicTo(x + width - 18, y + 9, x + 18, y + 9, x + 18, y + 44)
          ..lineTo(x + 18, 150),
        brush..color = color,
      );
    }

    arch(32, 15, 80, const Color(0xffb9afe6));
    arch(194, 57, 79, const Color(0xff9181cd));
    canvas.drawPath(
      Path()
        ..moveTo(48, 145)
        ..cubicTo(74, 85, 189, 105, 182, 0)
        ..lineTo(208, 0)
        ..cubicTo(230, 85, 136, 94, 130, 145),
      brush..color = AppColors.primary,
    );
    for (final p in const [
      (194.0, 22.0, 38.0),
      (183.0, 48.0, 48.0),
      (163.0, 73.0, 56.0),
      (131.0, 95.0, 64.0),
      (98.0, 119.0, 76.0),
    ]) {
      oval(p.$1, p.$2 + 4, p.$3, 17, const Color(0xff9986d4));
      oval(p.$1, p.$2, p.$3, 16, AppColors.planner);
    }
    void plant(double x, double y, double angle, Color color) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawLine(
        Offset.zero,
        const Offset(0, -66),
        brush
          ..color = color
          ..strokeWidth = 1.5,
      );
      for (int i = 0; i < 7; i++) {
        canvas.save();
        canvas.translate(0, -8 - i * 8);
        canvas.rotate(i.isEven ? 0.74 : -0.74);
        oval(0, -10, 10, 25, color);
        canvas.restore();
      }
      canvas.restore();
    }

    plant(10, 141, .52, const Color(0xff9fbeac));
    plant(14, 145, .94, const Color(0xffbfb5e5));
    plant(292, 146, -.38, const Color(0xff9688ce));
    plant(145, 60, -.48, const Color(0xff9fbeac));
    plant(151, 55, .42, AppColors.primary);
  }

  @override
  bool shouldRepaint(BridgeArt oldDelegate) => false;
}
