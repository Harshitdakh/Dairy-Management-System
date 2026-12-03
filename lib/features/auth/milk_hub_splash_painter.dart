import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../config/theme.dart';

/// Warm ivory splash background matching the MilkHub brand surface.
const Color kMilkHubSplashBg = Color(0xFFFFFDFB);

/// Total active animation duration from handoff blank to final collapse.
const Duration kSplashAnimDuration = Duration(milliseconds: 2971);

/// Reference logical viewport width (720px @ 1.70 px/dp).
const double kRefWidthDp = 720.0 / 1.70;

/// Renders the procedural 2971ms MilkHub splash animation (twin diagonal
/// rings, center dot -> capsule -> Milk Drop morph, flanking rings, and
/// fade-out handoff to the logo lockup).
class MilkHubSplashPainter extends CustomPainter {
  const MilkHubSplashPainter({required this.progress});

  /// Normalized timeline [0.0 .. 1.0] mapped to [0 .. 2971 ms].
  final double progress;

  static double _remap(double t, double startMs, double endMs) {
    final ms = t * 2971.0;
    if (ms <= startMs) return 0.0;
    if (ms >= endMs) return 1.0;
    return (ms - startMs) / (endMs - startMs);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = (size.width / kRefWidthDp).clamp(0.75, 1.35);
    final cx = size.width / 2.0;
    final cy = size.height / 2.0;
    final ms = progress * 2971.0;

    // 0..45ms: Handoff blank on #FFFDFB
    if (ms < 45.0) return;

    // Phase A (45..999ms): Twin diagonal rings + center dot -> capsule -> Milk Drop
    if (ms < 999.0) {
      _paintPhaseA(canvas, s, cx, cy);
      return;
    }

    // Phase B (999..2149ms): Solo Milk Drop + flanking rings + fade-out
    if (ms < 2149.0) {
      _paintPhaseB(canvas, size, s, cx, cy, ms);
    }
  }

  void _paintPhaseA(Canvas canvas, double s, double cx, double cy) {
    final expandT = Curves.easeOutCubic.transform(_remap(progress, 45.0, 217.0));
    final driftT = Curves.easeInOut.transform(_remap(progress, 217.0, 454.0));
    final capsuleT =
        Curves.easeInOutCubic.transform(_remap(progress, 454.0, 637.0));
    final exitT =
        Curves.easeInOutCubic.transform(_remap(progress, 637.0, 999.0));

    final orangePaint = Paint()
      ..color = AppTheme.primary
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final charcoalPaint = Paint()
      ..color = AppTheme.charcoal
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Ring geometry at peak zoom (217ms): outerR ~ 175dp, innerR ~ 101dp
    final ringScale = _lerp(0.06, 1.0, expandT);
    final outerR = 175.0 * ringScale * s;
    final innerR = 101.0 * ringScale * s;

    final baseDist = _lerp(18.0, 245.0, expandT) * s;
    final exitDist = exitT * 420.0 * s;
    final dist = baseDist + exitDist;

    // Angle of the twin rings: starts around -126 deg (top-left) / +54 deg (bottom-right)
    final angle = (-126.0 + driftT * 14.0 + exitT * 18.0) * math.pi / 180.0;
    final dx = math.cos(angle) * dist;
    final dy = math.sin(angle) * dist;

    // Smoothly transitions from cy + 12*s to cy - 24*s (M-arch center of logo.png)
    final centerY = cy + 12.0 * s - exitT * 36.0 * s;

    if (exitT < 0.98) {
      _drawRing(
        canvas,
        Offset(cx + dx, centerY + dy),
        outerR,
        innerR,
        orangePaint,
      );
      _drawRing(
        canvas,
        Offset(cx - dx, centerY - dy),
        outerR,
        innerR,
        charcoalPaint,
      );
    }

    // Center dot -> capsule (454..637ms) -> vertical Milk Drop (637..999ms)
    final dotR = _lerp(3.0, 20.0, expandT) * s;
    final capLen = _lerp(dotR * 2.0, 118.0 * s, capsuleT);
    final capThick = _lerp(dotR * 2.0, 28.0 * s, capsuleT);

    canvas.save();
    canvas.translate(cx, centerY);

    if (exitT <= 0.0) {
      canvas.rotate(-36.0 * math.pi / 180.0);
      final rect =
          Rect.fromCenter(center: Offset.zero, width: capLen, height: capThick);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(capThick / 2.0)),
        orangePaint,
      );
    } else {
      // Rotate upright from +54 deg (capsule perpendicular to -126 deg) to 0 deg
      final rotDeg = _lerp(54.0, 0.0, exitT);
      canvas.rotate(rotDeg * math.pi / 180.0);

      final halfW = _lerp(capThick / 2.0, 17.0 * s, exitT);
      final halfH = _lerp(capLen / 2.0, 25.0 * s, exitT);
      final tipSharpness = _lerp(0.85, 0.04, exitT);
      _drawMilkDrop(canvas, halfW, halfH, tipSharpness, orangePaint);
    }

    canvas.restore();
  }

  void _paintPhaseB(
    Canvas canvas,
    Size size,
    double s,
    double cx,
    double cy,
    double ms,
  ) {
    final dropCenterY = cy - 24.0 * s;

    // Fade-out (1850..2149ms) as logo.png fades in on top
    final fadeOutT =
        Curves.easeOut.transform(_remap(progress, 1850.0, 2149.0));
    final alpha = (1.0 - fadeOutT).clamp(0.0, 1.0);
    if (alpha <= 0.0) return;

    final orangePaint = Paint()
      ..color = AppTheme.primary.withValues(alpha: alpha)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final charcoalPaint = Paint()
      ..color = AppTheme.charcoal.withValues(alpha: alpha)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final ringOuterR = 27.5 * s;
    final ringInnerR = 15.8 * s;
    final ringSpacing = 34.0 * s;

    // Left #121417 Charcoal ring slide-in (1240..1430ms)
    final leftSlideT =
        Curves.easeOutCubic.transform(_remap(progress, 1240.0, 1430.0));
    if (leftSlideT > 0.0) {
      final leftX = _lerp(
        -ringOuterR - 40.0 * s,
        cx - ringSpacing,
        leftSlideT,
      );
      _drawRing(
        canvas,
        Offset(leftX, dropCenterY),
        ringOuterR,
        ringInnerR,
        charcoalPaint,
      );
    }

    // Right #FF5C00 Orange ring slide-in (1570..1745ms)
    final rightSlideT =
        Curves.easeOutCubic.transform(_remap(progress, 1570.0, 1745.0));
    if (rightSlideT > 0.0) {
      final rightX = _lerp(
        size.width + ringOuterR + 40.0 * s,
        cx + ringSpacing,
        rightSlideT,
      );
      _drawRing(
        canvas,
        Offset(rightX, dropCenterY),
        ringOuterR,
        ringInnerR,
        orangePaint,
      );
    }

    // Subtle easeOutBack settle (1575..1800ms) on the central Milk Drop
    double dropScale = 1.0;
    if (ms >= 1575.0 && ms < 1800.0) {
      final settleT =
          Curves.easeOutBack.transform(_remap(progress, 1575.0, 1800.0));
      dropScale = _lerp(0.92, 1.0, settleT);
    }

    canvas.save();
    canvas.translate(cx, dropCenterY);
    canvas.scale(dropScale, dropScale);
    _drawMilkDrop(canvas, 17.0 * s, 25.0 * s, 0.04, orangePaint);
    canvas.restore();
  }

  /// Draws a crisp vertical Milk Drop silhouette centered at (0, 0) using
  /// symmetric cubic Beziers (pointed top tip, rounded bottom bulb).
  void _drawMilkDrop(
    Canvas canvas,
    double halfW,
    double halfH,
    double tipSharpness,
    Paint paint,
  ) {
    final bulbY = halfH * 0.28;
    final path = Path()
      ..moveTo(0.0, -halfH)
      ..cubicTo(
        halfW * tipSharpness,
        -halfH + halfH * 0.44,
        halfW,
        0.0,
        halfW,
        bulbY,
      )
      ..cubicTo(
        halfW,
        halfH * 0.72,
        halfW * 0.56,
        halfH,
        0.0,
        halfH,
      )
      ..cubicTo(
        -halfW * 0.56,
        halfH,
        -halfW,
        halfH * 0.72,
        -halfW,
        bulbY,
      )
      ..cubicTo(
        -halfW,
        0.0,
        -halfW * tipSharpness,
        -halfH + halfH * 0.44,
        0.0,
        -halfH,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawRing(
    Canvas canvas,
    Offset center,
    double outerR,
    double innerR,
    Paint paint,
  ) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: center, radius: outerR))
      ..addOval(Rect.fromCircle(center: center, radius: innerR));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant MilkHubSplashPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
