import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';

/// Bazaroo mark: a market bag in a rounded green tile, with a warm
/// marigold "smile" handle and a sprouting leaf (local + growth).
class BazarooMark extends StatelessWidget {
  const BazarooMark({super.key, this.size = 48, this.onDark = false});

  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _MarkPainter(onDark: onDark)),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({required this.onDark});
  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final tile = RRect.fromRectAndRadius(
        Offset.zero & size, Radius.circular(s * 0.28));
    if (onDark) {
      canvas.drawRRect(tile, Paint()..color = Colors.white);
    } else {
      canvas.drawRRect(
        tile,
        Paint()
          ..shader = AppColors.gradientPrimary
              .createShader(Offset.zero & size),
      );
    }
    final bagColor = onDark ? AppColors.primary : Colors.white;

    // Handle
    final handle = Paint()
      ..color = bagColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.075
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(s * 0.5, s * 0.40), width: s * 0.30, height: s * 0.30),
      math.pi,
      math.pi,
      false,
      handle,
    );

    // Bag body
    final body = Path()
      ..moveTo(s * 0.24, s * 0.40)
      ..lineTo(s * 0.76, s * 0.40)
      ..lineTo(s * 0.72, s * 0.78)
      ..quadraticBezierTo(s * 0.71, s * 0.82, s * 0.66, s * 0.82)
      ..lineTo(s * 0.34, s * 0.82)
      ..quadraticBezierTo(s * 0.29, s * 0.82, s * 0.28, s * 0.78)
      ..close();
    canvas.drawPath(body, Paint()..color = bagColor);

    // Smile
    final smile = Paint()
      ..color = AppColors.secondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.07
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(s * 0.5, s * 0.56), width: s * 0.28, height: s * 0.2),
      0.15,
      math.pi - 0.3,
      false,
      smile,
    );

    // Leaf
    final leaf = Path()
      ..moveTo(s * 0.66, s * 0.30)
      ..quadraticBezierTo(s * 0.70, s * 0.12, s * 0.86, s * 0.12)
      ..quadraticBezierTo(s * 0.84, s * 0.28, s * 0.66, s * 0.30)
      ..close();
    canvas.drawPath(leaf, Paint()..color = AppColors.secondary);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.onDark != onDark;
}

/// Mark + "Bazaroo" wordmark + optional Bangla name.
class BazarooLogo extends StatelessWidget {
  const BazarooLogo({
    super.key,
    this.size = 40,
    this.showBangla = true,
    this.onDark = false,
  });

  final double size;
  final bool showBangla;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final color = onDark ? Colors.white : AppColors.primaryDark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BazarooMark(size: size, onDark: onDark),
        SizedBox(width: size * 0.25),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(children: [
                TextSpan(text: 'Bazar', style: TextStyle(color: color)),
                const TextSpan(
                    text: 'oo', style: TextStyle(color: AppColors.secondary)),
              ]),
              style: GoogleFonts.poppins(
                fontSize: size * 0.55,
                fontWeight: FontWeight.w700,
                height: 1.05,
                letterSpacing: -0.3,
              ),
            ),
            if (showBangla)
              Text(
                'বাজারু',
                style: TextStyle(
                  fontSize: size * 0.30,
                  fontWeight: FontWeight.w600,
                  color: onDark ? Colors.white70 : AppColors.textMuted,
                  height: 1.1,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// "Bazaroo" wordmark on its own.
class BazarooWordmark extends StatelessWidget {
  const BazarooWordmark({super.key, this.fontSize = 28, this.onDark = false});
  final double fontSize;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: [
        TextSpan(
            text: 'Bazar',
            style: TextStyle(
                color: onDark ? Colors.white : AppColors.primaryDark)),
        TextSpan(
            text: 'oo',
            style: TextStyle(
                color: onDark ? const Color(0xFFFFD166) : AppColors.secondary)),
      ]),
      style: GoogleFonts.poppins(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.1,
      ),
    );
  }
}
