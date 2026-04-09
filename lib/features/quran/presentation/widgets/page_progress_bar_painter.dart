import 'dart:math' as math;
import 'package:flutter/material.dart';

/// رسام شريط التقدّم — إطار طولي مزدوج بزخارف مصحفية (أفقي أو عمودي).
class PageProgressBarPainter extends CustomPainter {
  PageProgressBarPainter({
    required this.outerColor,
    required this.innerColor,
    this.cornerRadius = 10,
    this.progress = 0,
    this.vertical = false,
  });

  final Color outerColor;
  final Color innerColor;
  final double cornerRadius;
  /// القيمة من 0 إلى 1 (نسبة التقدّم).
  final double progress;
  /// true = شريط عمودي (طولي بجانب الصفحة).
  final bool vertical;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const strokeOuter = 2.0;
    const strokeInner = 1.0;
    const gap = 5.0;

    // ─── حد خارجي سميك (إطار الشريط) ───
    final outerRect = Rect.fromLTWH(strokeOuter / 2, strokeOuter / 2, w - strokeOuter, h - strokeOuter);
    final outerRRect = RRect.fromRectAndRadius(outerRect, Radius.circular(cornerRadius));
    final outerPaint = Paint()
      ..color = outerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeOuter;
    canvas.drawRRect(outerRRect, outerPaint);

    // ─── خط زخرفي رفيع داخلي ───
    final midRect = Rect.fromLTWH(strokeOuter + 2, strokeOuter + 2, w - 2 * (strokeOuter + 2), h - 2 * (strokeOuter + 2));
    if (midRect.width > 0 && midRect.height > 0) {
      final midRRect = RRect.fromRectAndRadius(midRect, Radius.circular(cornerRadius - 2));
      final midPaint = Paint()
        ..color = outerColor.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      canvas.drawRRect(midRRect, midPaint);
    }

    // ─── حد داخلي رفيع ───
    final innerRect = Rect.fromLTWH(strokeOuter + gap, strokeOuter + gap, w - 2 * (strokeOuter + gap), h - 2 * (strokeOuter + gap));
    if (innerRect.width > 0 && innerRect.height > 0) {
      final innerRRect = RRect.fromRectAndRadius(innerRect, Radius.circular(cornerRadius - 3));
      final innerPaint = Paint()
        ..color = innerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeInner;
      canvas.drawRRect(innerRRect, innerPaint);
    }

    final dotPaint = Paint()
      ..color = outerColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    const dotR = 2.0;
    final linePaint = Paint()
      ..color = outerColor.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    if (vertical) {
      // ─── زخرفة أعلى وأسفل الشريط العمودي ───
      final cx = w / 2;
      canvas.drawCircle(Offset(cx, 14), dotR, dotPaint);
      canvas.drawCircle(Offset(cx, h - 14), dotR, dotPaint);
      canvas.drawLine(Offset(cx, 8), Offset(cx, 20), linePaint);
      canvas.drawLine(Offset(cx, h - 20), Offset(cx, h - 8), linePaint);
    } else {
      // ─── زخرفة طرفي الشريط الأفقي ───
      final cy = h / 2;
      canvas.drawCircle(Offset(14, cy), dotR, dotPaint);
      canvas.drawCircle(Offset(w - 14, cy), dotR, dotPaint);
      canvas.drawLine(Offset(8, cy), Offset(20, cy), linePaint);
      canvas.drawLine(Offset(w - 20, cy), Offset(w - 8, cy), linePaint);
    }

    // ─── قوس ربع دائرة صغير في الزوايا ───
    final arcPaint = Paint()
      ..color = outerColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const arcR = 6.0;
    final arcRectTL = Rect.fromLTWH(3, 3, arcR * 2, arcR * 2);
    final arcRectTR = Rect.fromLTWH(w - 3 - arcR * 2, 3, arcR * 2, arcR * 2);
    final arcRectBL = Rect.fromLTWH(3, h - 3 - arcR * 2, arcR * 2, arcR * 2);
    final arcRectBR = Rect.fromLTWH(w - 3 - arcR * 2, h - 3 - arcR * 2, arcR * 2, arcR * 2);
    canvas.drawArc(arcRectTL, math.pi, math.pi / 2, false, arcPaint);
    canvas.drawArc(arcRectTR, -math.pi / 2, math.pi / 2, false, arcPaint);
    canvas.drawArc(arcRectBL, math.pi / 2, math.pi / 2, false, arcPaint);
    canvas.drawArc(arcRectBR, 0, math.pi / 2, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant PageProgressBarPainter old) {
    return old.outerColor != outerColor ||
        old.innerColor != innerColor ||
        old.cornerRadius != cornerRadius ||
        old.progress != progress ||
        old.vertical != vertical;
  }
}
