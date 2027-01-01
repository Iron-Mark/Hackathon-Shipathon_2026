// Original programmatic icon set. Vector strokes drawn with CustomPainter so
// the HUD, Codex and panels share one coherent style and stay readable in
// grayscale (status is never color-only).
import 'package:flutter/material.dart';

enum IronIconKind {
  hydration,
  fatigue,
  quest,
  interaction,
  codex,
  press,
  isolation,
  recovery,
  locked,
  xp,
  check,
  menu,
  assetGrid,
  assetEquipment,
  assetPerson,
  assetCardio,
  assetArena,
  assetMarket,
  assetMobility,
  assetData,
  assetAudio,
  assetImage,
  assetSpritesheet,
  search,
  close,
  copy,
  rotateLeft,
  rotateRight,
  fullscreen,
  play,
  stop,
  settings,
  inventory,
  pause,
  info,
  decrease,
  increase,
  save,
  basket,
  circle,
  radio,
  location,
  chevronDown,
}

class IronIcon extends StatelessWidget {
  const IronIcon(this.kind, {super.key, this.size = 20, this.color});
  final IronIconKind kind;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Colors.white;
    return Semantics(
      label: kind.name,
      child: CustomPaint(
        size: Size.square(size),
        painter: _IronIconPainter(kind, c),
      ),
    );
  }
}

class _IronIconPainter extends CustomPainter {
  _IronIconPainter(this.kind, this.color);
  final IronIconKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    Offset p(double x, double y) => Offset(x * s, y * s);

    switch (kind) {
      case IronIconKind.hydration:
        final path = Path()
          ..moveTo(s * 0.5, s * 0.08)
          ..cubicTo(s * 0.5, s * 0.3, s * 0.18, s * 0.45, s * 0.18, s * 0.66)
          ..arcToPoint(p(0.82, 0.66), radius: Radius.circular(s * 0.32))
          ..cubicTo(s * 0.82, s * 0.45, s * 0.5, s * 0.3, s * 0.5, s * 0.08)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawLine(
          p(0.36, 0.7),
          p(0.44, 0.8),
          stroke
            ..color = Colors.black.withValues(alpha: 0.35)
            ..strokeWidth = s * 0.07,
        );
      case IronIconKind.fatigue:
        final path = Path()
          ..moveTo(s * 0.58, s * 0.06)
          ..lineTo(s * 0.22, s * 0.56)
          ..lineTo(s * 0.48, s * 0.56)
          ..lineTo(s * 0.4, s * 0.94)
          ..lineTo(s * 0.78, s * 0.42)
          ..lineTo(s * 0.52, s * 0.42)
          ..close();
        canvas.drawPath(path, fill);
      case IronIconKind.quest:
        canvas.drawLine(p(0.25, 0.1), p(0.25, 0.92), stroke);
        final flag = Path()
          ..moveTo(s * 0.28, s * 0.14)
          ..lineTo(s * 0.8, s * 0.14)
          ..lineTo(s * 0.66, s * 0.34)
          ..lineTo(s * 0.8, s * 0.54)
          ..lineTo(s * 0.28, s * 0.54)
          ..close();
        canvas.drawPath(flag, fill);
      case IronIconKind.interaction:
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.12, s * 0.12, s * 0.76, s * 0.76),
          Radius.circular(s * 0.14),
        );
        canvas.drawRRect(r, stroke);
        canvas.drawLine(p(0.34, 0.5), p(0.66, 0.5), stroke);
        canvas.drawLine(p(0.5, 0.34), p(0.5, 0.66), stroke);
      case IronIconKind.codex:
        final book = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.16, s * 0.1, s * 0.68, s * 0.8),
          Radius.circular(s * 0.06),
        );
        canvas.drawRRect(book, stroke);
        canvas.drawLine(p(0.3, 0.1), p(0.3, 0.9), stroke);
        canvas.drawLine(p(0.44, 0.32), p(0.72, 0.32), stroke);
        canvas.drawLine(p(0.44, 0.5), p(0.72, 0.5), stroke);
      case IronIconKind.press:
        // Barbell with an upward arrow: pressing.
        canvas.drawLine(p(0.1, 0.72), p(0.9, 0.72), stroke);
        canvas.drawRect(
          Rect.fromLTWH(s * 0.1, s * 0.58, s * 0.14, s * 0.28),
          fill,
        );
        canvas.drawRect(
          Rect.fromLTWH(s * 0.76, s * 0.58, s * 0.14, s * 0.28),
          fill,
        );
        canvas.drawLine(p(0.5, 0.5), p(0.5, 0.12), stroke);
        canvas.drawLine(p(0.34, 0.28), p(0.5, 0.12), stroke);
        canvas.drawLine(p(0.66, 0.28), p(0.5, 0.12), stroke);
      case IronIconKind.isolation:
        // Two cables converging: adduction / isolation.
        final left = Path()
          ..moveTo(s * 0.12, s * 0.16)
          ..quadraticBezierTo(s * 0.2, s * 0.7, s * 0.5, s * 0.84);
        final right = Path()
          ..moveTo(s * 0.88, s * 0.16)
          ..quadraticBezierTo(s * 0.8, s * 0.7, s * 0.5, s * 0.84);
        canvas.drawPath(left, stroke);
        canvas.drawPath(right, stroke);
        canvas.drawCircle(p(0.12, 0.16), s * 0.08, fill);
        canvas.drawCircle(p(0.88, 0.16), s * 0.08, fill);
      case IronIconKind.recovery:
        // Leaf / mat: calm recovery.
        final leaf = Path()
          ..moveTo(s * 0.18, s * 0.82)
          ..quadraticBezierTo(s * 0.12, s * 0.3, s * 0.82, s * 0.18)
          ..quadraticBezierTo(s * 0.7, s * 0.88, s * 0.18, s * 0.82)
          ..close();
        canvas.drawPath(leaf, stroke);
        canvas.drawLine(p(0.22, 0.78), p(0.68, 0.32), stroke);
      case IronIconKind.locked:
        final body = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.2, s * 0.44, s * 0.6, s * 0.46),
          Radius.circular(s * 0.08),
        );
        canvas.drawRRect(body, fill);
        final shackle = Path()
          ..moveTo(s * 0.32, s * 0.44)
          ..lineTo(s * 0.32, s * 0.3)
          ..arcToPoint(p(0.68, 0.3), radius: Radius.circular(s * 0.18))
          ..lineTo(s * 0.68, s * 0.44);
        canvas.drawPath(shackle, stroke);
      case IronIconKind.xp:
        // Rising chevrons: progression.
        for (var i = 0; i < 2; i++) {
          final y = 0.42 + i * 0.3;
          final path = Path()
            ..moveTo(s * 0.18, s * (y + 0.16))
            ..lineTo(s * 0.5, s * (y - 0.14))
            ..lineTo(s * 0.82, s * (y + 0.16));
          canvas.drawPath(path, stroke);
        }
      case IronIconKind.check:
        final path = Path()
          ..moveTo(s * 0.18, s * 0.52)
          ..lineTo(s * 0.42, s * 0.76)
          ..lineTo(s * 0.84, s * 0.26);
        canvas.drawPath(path, stroke);
      case IronIconKind.menu:
        for (var i = 0; i < 3; i++) {
          final y = 0.26 + i * 0.24;
          canvas.drawLine(p(0.16, y), p(0.84, y), stroke);
        }
      case IronIconKind.assetGrid:
        for (var row = 0; row < 2; row++) {
          for (var column = 0; column < 2; column++) {
            final rect = RRect.fromRectAndRadius(
              Rect.fromLTWH(
                s * (0.12 + column * 0.42),
                s * (0.12 + row * 0.42),
                s * 0.34,
                s * 0.34,
              ),
              Radius.circular(s * 0.05),
            );
            canvas.drawRRect(rect, row == 0 && column == 0 ? fill : stroke);
          }
        }
      case IronIconKind.assetEquipment:
        canvas.drawLine(p(0.12, 0.5), p(0.88, 0.5), stroke);
        for (final x in [0.2, 0.7]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(s * x, s * 0.25, s * 0.12, s * 0.5),
              Radius.circular(s * 0.04),
            ),
            fill,
          );
        }
        canvas.drawLine(p(0.45, 0.42), p(0.45, 0.58), stroke);
        canvas.drawLine(p(0.55, 0.42), p(0.55, 0.58), stroke);
      case IronIconKind.assetPerson:
        canvas.drawCircle(p(0.5, 0.24), s * 0.13, fill);
        final body = Path()
          ..moveTo(s * 0.22, s * 0.86)
          ..lineTo(s * 0.28, s * 0.62)
          ..quadraticBezierTo(s * 0.5, s * 0.42, s * 0.72, s * 0.62)
          ..lineTo(s * 0.78, s * 0.86);
        canvas.drawPath(body, stroke);
        canvas.drawLine(p(0.28, 0.65), p(0.72, 0.65), stroke);
      case IronIconKind.assetCardio:
        canvas.drawCircle(p(0.59, 0.18), s * 0.1, fill);
        canvas.drawLine(p(0.55, 0.32), p(0.43, 0.57), stroke);
        canvas.drawLine(p(0.5, 0.4), p(0.77, 0.48), stroke);
        canvas.drawLine(p(0.51, 0.41), p(0.29, 0.48), stroke);
        canvas.drawLine(p(0.43, 0.57), p(0.7, 0.7), stroke);
        canvas.drawLine(p(0.7, 0.7), p(0.83, 0.88), stroke);
        canvas.drawLine(p(0.43, 0.57), p(0.27, 0.75), stroke);
        canvas.drawLine(p(0.27, 0.75), p(0.13, 0.86), stroke);
      case IronIconKind.assetArena:
        final arch = Path()
          ..moveTo(s * 0.16, s * 0.86)
          ..lineTo(s * 0.16, s * 0.52)
          ..quadraticBezierTo(s * 0.5, s * 0.08, s * 0.84, s * 0.52)
          ..lineTo(s * 0.84, s * 0.86);
        canvas.drawPath(arch, stroke);
        canvas.drawLine(p(0.16, 0.86), p(0.84, 0.86), stroke);
        canvas.drawLine(p(0.34, 0.68), p(0.66, 0.68), stroke);
        canvas.drawLine(p(0.42, 0.52), p(0.58, 0.52), stroke);
      case IronIconKind.assetMarket:
        canvas.drawRect(
          Rect.fromLTWH(s * 0.2, s * 0.4, s * 0.6, s * 0.46),
          stroke,
        );
        final awning = Path()
          ..moveTo(s * 0.14, s * 0.4)
          ..lineTo(s * 0.25, s * 0.2)
          ..lineTo(s * 0.75, s * 0.2)
          ..lineTo(s * 0.86, s * 0.4);
        canvas.drawPath(awning, stroke);
        canvas.drawLine(p(0.4, 0.64), p(0.4, 0.86), stroke);
        canvas.drawLine(p(0.6, 0.64), p(0.6, 0.86), stroke);
      case IronIconKind.assetMobility:
        final leaf = Path()
          ..moveTo(s * 0.18, s * 0.82)
          ..quadraticBezierTo(s * 0.12, s * 0.3, s * 0.82, s * 0.18)
          ..quadraticBezierTo(s * 0.7, s * 0.88, s * 0.18, s * 0.82)
          ..close();
        canvas.drawPath(leaf, stroke);
        canvas.drawLine(p(0.22, 0.78), p(0.7, 0.3), stroke);
        canvas.drawLine(p(0.42, 0.58), p(0.35, 0.36), stroke);
        canvas.drawLine(p(0.52, 0.48), p(0.72, 0.52), stroke);
      case IronIconKind.assetData:
        final page = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.2, s * 0.1, s * 0.6, s * 0.8),
          Radius.circular(s * 0.06),
        );
        canvas.drawRRect(page, stroke);
        canvas.drawCircle(p(0.34, 0.36), s * 0.04, fill);
        canvas.drawCircle(p(0.34, 0.56), s * 0.04, fill);
        canvas.drawLine(p(0.46, 0.36), p(0.68, 0.36), stroke);
        canvas.drawLine(p(0.46, 0.56), p(0.68, 0.56), stroke);
        canvas.drawLine(p(0.3, 0.74), p(0.7, 0.74), stroke);
      case IronIconKind.assetAudio:
        for (var i = 0; i < 5; i++) {
          final x = 0.18 + i * 0.16;
          final height = [0.22, 0.42, 0.7, 0.46, 0.25][i];
          canvas.drawLine(
            p(x, 0.5 - height / 2),
            p(x, 0.5 + height / 2),
            stroke,
          );
        }
      case IronIconKind.assetImage:
        final frame = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.1, s * 0.16, s * 0.8, s * 0.68),
          Radius.circular(s * 0.06),
        );
        canvas.drawRRect(frame, stroke);
        canvas.drawCircle(p(0.69, 0.35), s * 0.08, fill);
        final mountain = Path()
          ..moveTo(s * 0.18, s * 0.74)
          ..lineTo(s * 0.42, s * 0.48)
          ..lineTo(s * 0.56, s * 0.62)
          ..lineTo(s * 0.68, s * 0.5)
          ..lineTo(s * 0.82, s * 0.74)
          ..close();
        canvas.drawPath(mountain, fill);
      case IronIconKind.assetSpritesheet:
        for (var row = 0; row < 3; row++) {
          for (var column = 0; column < 3; column++) {
            final rect = Rect.fromLTWH(
              s * (0.15 + column * 0.24),
              s * (0.15 + row * 0.24),
              s * 0.18,
              s * 0.18,
            );
            canvas.drawRect(rect, row == 1 && column == 1 ? fill : stroke);
          }
        }
      case IronIconKind.search:
        canvas.drawCircle(p(0.42, 0.42), s * 0.26, stroke);
        canvas.drawLine(p(0.61, 0.61), p(0.86, 0.86), stroke);
      case IronIconKind.close:
        canvas.drawLine(p(0.24, 0.24), p(0.76, 0.76), stroke);
        canvas.drawLine(p(0.76, 0.24), p(0.24, 0.76), stroke);
      case IronIconKind.copy:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.18, s * 0.12, s * 0.5, s * 0.62),
            Radius.circular(s * 0.06),
          ),
          stroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.34, s * 0.28, s * 0.5, s * 0.62),
            Radius.circular(s * 0.06),
          ),
          fill,
        );
      case IronIconKind.rotateLeft:
        final arc = Path()
          ..moveTo(s * 0.72, s * 0.3)
          ..cubicTo(s * 0.88, s * 0.55, s * 0.7, s * 0.84, s * 0.46, s * 0.82)
          ..cubicTo(s * 0.23, s * 0.8, s * 0.13, s * 0.56, s * 0.25, s * 0.38);
        canvas.drawPath(arc, stroke);
        canvas.drawLine(p(0.72, 0.3), p(0.52, 0.28), stroke);
        canvas.drawLine(p(0.72, 0.3), p(0.7, 0.5), stroke);
      case IronIconKind.rotateRight:
        final arc = Path()
          ..moveTo(s * 0.28, s * 0.3)
          ..cubicTo(s * 0.12, s * 0.55, s * 0.3, s * 0.84, s * 0.54, s * 0.82)
          ..cubicTo(s * 0.77, s * 0.8, s * 0.87, s * 0.56, s * 0.75, s * 0.38);
        canvas.drawPath(arc, stroke);
        canvas.drawLine(p(0.28, 0.3), p(0.48, 0.28), stroke);
        canvas.drawLine(p(0.28, 0.3), p(0.3, 0.5), stroke);
      case IronIconKind.fullscreen:
        canvas.drawLine(p(0.14, 0.38), p(0.14, 0.14), stroke);
        canvas.drawLine(p(0.14, 0.14), p(0.38, 0.14), stroke);
        canvas.drawLine(p(0.62, 0.14), p(0.86, 0.14), stroke);
        canvas.drawLine(p(0.86, 0.14), p(0.86, 0.38), stroke);
        canvas.drawLine(p(0.14, 0.62), p(0.14, 0.86), stroke);
        canvas.drawLine(p(0.14, 0.86), p(0.38, 0.86), stroke);
        canvas.drawLine(p(0.62, 0.86), p(0.86, 0.86), stroke);
        canvas.drawLine(p(0.86, 0.62), p(0.86, 0.86), stroke);
      case IronIconKind.play:
        final triangle = Path()
          ..moveTo(s * 0.3, s * 0.16)
          ..lineTo(s * 0.82, s * 0.5)
          ..lineTo(s * 0.3, s * 0.84)
          ..close();
        canvas.drawPath(triangle, fill);
      case IronIconKind.stop:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.22, s * 0.22, s * 0.56, s * 0.56),
            Radius.circular(s * 0.06),
          ),
          fill,
        );
      case IronIconKind.settings:
        canvas.drawCircle(p(0.5, 0.5), s * 0.31, stroke);
        canvas.drawCircle(p(0.5, 0.5), s * 0.11, fill);
        canvas.drawLine(p(0.5, 0.08), p(0.5, 0.18), stroke);
        canvas.drawLine(p(0.5, 0.82), p(0.5, 0.92), stroke);
        canvas.drawLine(p(0.08, 0.5), p(0.18, 0.5), stroke);
        canvas.drawLine(p(0.82, 0.5), p(0.92, 0.5), stroke);
      case IronIconKind.inventory:
        final crate = Path()
          ..moveTo(s * 0.12, s * 0.34)
          ..lineTo(s * 0.5, s * 0.14)
          ..lineTo(s * 0.88, s * 0.34)
          ..lineTo(s * 0.5, s * 0.54)
          ..close();
        canvas.drawPath(crate, stroke);
        canvas.drawLine(p(0.12, 0.34), p(0.12, 0.76), stroke);
        canvas.drawLine(p(0.5, 0.54), p(0.5, 0.92), stroke);
        canvas.drawLine(p(0.88, 0.34), p(0.88, 0.76), stroke);
        canvas.drawLine(p(0.12, 0.76), p(0.5, 0.92), stroke);
        canvas.drawLine(p(0.88, 0.76), p(0.5, 0.92), stroke);
      case IronIconKind.pause:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.2, s * 0.16, s * 0.22, s * 0.68),
            Radius.circular(s * 0.06),
          ),
          fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.58, s * 0.16, s * 0.22, s * 0.68),
            Radius.circular(s * 0.06),
          ),
          fill,
        );
      case IronIconKind.info:
        canvas.drawCircle(p(0.5, 0.5), s * 0.39, stroke);
        canvas.drawCircle(p(0.5, 0.29), s * 0.045, fill);
        canvas.drawLine(p(0.5, 0.43), p(0.5, 0.73), stroke);
      case IronIconKind.decrease:
        canvas.drawLine(p(0.2, 0.5), p(0.8, 0.5), stroke);
      case IronIconKind.increase:
        canvas.drawLine(p(0.2, 0.5), p(0.8, 0.5), stroke);
        canvas.drawLine(p(0.5, 0.2), p(0.5, 0.8), stroke);
      case IronIconKind.save:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.14, s * 0.1, s * 0.72, s * 0.8),
            Radius.circular(s * 0.08),
          ),
          stroke,
        );
        canvas.drawRect(
          Rect.fromLTWH(s * 0.29, s * 0.12, s * 0.42, s * 0.26),
          stroke,
        );
        canvas.drawRect(
          Rect.fromLTWH(s * 0.28, s * 0.58, s * 0.44, s * 0.28),
          stroke,
        );
      case IronIconKind.basket:
        final basket = Path()
          ..moveTo(s * 0.16, s * 0.4)
          ..lineTo(s * 0.84, s * 0.4)
          ..lineTo(s * 0.74, s * 0.84)
          ..lineTo(s * 0.26, s * 0.84)
          ..close();
        canvas.drawPath(basket, stroke);
        final handle = Path()
          ..moveTo(s * 0.3, s * 0.4)
          ..quadraticBezierTo(s * 0.5, s * 0.02, s * 0.7, s * 0.4);
        canvas.drawPath(handle, stroke);
        canvas.drawLine(p(0.4, 0.5), p(0.43, 0.75), stroke);
        canvas.drawLine(p(0.6, 0.5), p(0.57, 0.75), stroke);
      case IronIconKind.circle:
        canvas.drawCircle(p(0.5, 0.5), s * 0.34, stroke);
      case IronIconKind.radio:
        canvas.drawCircle(p(0.5, 0.5), s * 0.36, stroke);
        canvas.drawCircle(p(0.5, 0.5), s * 0.18, fill);
      case IronIconKind.location:
        final pin = Path()
          ..moveTo(s * 0.5, s * 0.92)
          ..cubicTo(s * 0.42, s * 0.76, s * 0.18, s * 0.52, s * 0.18, s * 0.38)
          ..arcToPoint(p(0.82, 0.38), radius: Radius.circular(s * 0.32))
          ..cubicTo(s * 0.82, s * 0.52, s * 0.58, s * 0.76, s * 0.5, s * 0.92)
          ..close();
        canvas.drawPath(pin, stroke);
        canvas.drawCircle(p(0.5, 0.38), s * 0.1, stroke);
      case IronIconKind.chevronDown:
        final chevron = Path()
          ..moveTo(s * 0.2, s * 0.38)
          ..lineTo(s * 0.5, s * 0.66)
          ..lineTo(s * 0.8, s * 0.38);
        canvas.drawPath(chevron, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _IronIconPainter old) =>
      old.kind != kind || old.color != color;
}
