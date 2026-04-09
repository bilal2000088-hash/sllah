import 'dart:math' as math;
import 'package:flutter/material.dart';

/// إطار مصحف مطرز — حدود متعددة وزوايا زخرفية إسلامية احترافية.
class MushafFramePainter extends CustomPainter {
  MushafFramePainter({
    required this.outerColor,
    required this.innerColor,
    this.cornerRadius = 12,
    this.outerWidth = 3,
    this.innerWidth = 1,
    this.gap = 8,
    this.accentColor,
    this.classicMushafStyle = false,
  });

  final Color outerColor;
  final Color innerColor;
  final double cornerRadius;
  final double outerWidth;
  final double innerWidth;
  final double gap;
  final Color? accentColor;
  /// شكل المصحف المطبوع: إطار مزدوج بسيط دون زخارف زوايا أو جوانب.
  final bool classicMushafStyle;

  Color get _accent => accentColor ?? outerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // ─── الطبقة الأولى: حد خارجي سميك ───
    final outerRect = rect.deflate(outerWidth / 2);
    final outerRRect = RRect.fromRectAndRadius(
      outerRect,
      Radius.circular(cornerRadius),
    );
    final outerPaint = Paint()
      ..color = outerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = outerWidth;
    canvas.drawRRect(outerRRect, outerPaint);

    // ─── الطبقة الثانية: خط زخرفي رفيع ───
    final midRect = rect.deflate(outerWidth + gap * 0.4);
    if (midRect.width > 0 && midRect.height > 0) {
      final midRRect = RRect.fromRectAndRadius(
        midRect,
        Radius.circular(cornerRadius - 2),
      );
      final midPaint = Paint()
        ..color = _accent.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      canvas.drawRRect(midRRect, midPaint);
    }

    // ─── الطبقة الثالثة: حد داخلي رفيع ───
    final innerRect = rect.deflate(outerWidth + gap);
    if (innerRect.width > 0 && innerRect.height > 0) {
      final innerRRect = RRect.fromRectAndRadius(
        innerRect,
        Radius.circular(cornerRadius - 4),
      );
      final innerPaint = Paint()
        ..color = innerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = innerWidth;
      canvas.drawRRect(innerRRect, innerPaint);
    }

    if (classicMushafStyle) return;

    // ─── زخرفة الزوايا الأربع — طراز إسلامي احترافي ───
    const cornerSize = 44.0;
    _drawCornerOrnament(canvas, 0, 0, 0, cornerSize, size);
    _drawCornerOrnament(canvas, size.width, 0, math.pi / 2, cornerSize, size);
    _drawCornerOrnament(canvas, size.width, size.height, math.pi, cornerSize, size);
    _drawCornerOrnament(canvas, 0, size.height, -math.pi / 2, cornerSize, size);

    // ─── نقاط وزخارف منتصف الأضلاع ───
    _drawSideOrnaments(canvas, size);
  }

  void _drawCornerOrnament(Canvas canvas, double x, double y, double rotation, double s, Size pageSize) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rotation);

    final strokePaint = Paint()
      ..color = outerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final thinPaint = Paint()
      ..color = _accent.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final fillPaint = Paint()
      ..color = _accent.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    // L خارجي (الحد الرئيسي)
    final path = Path()
      ..moveTo(s, 0)
      ..lineTo(0, 0)
      ..lineTo(0, s);
    canvas.drawPath(path, strokePaint);

    // L داخلي مزدوج (شريط مطرز)
    const inset = 6.0;
    final innerPath = Path()
      ..moveTo(s - inset, inset)
      ..lineTo(inset, inset)
      ..lineTo(inset, s - inset);
    canvas.drawPath(innerPath, thinPaint);

    const inset2 = 11.0;
    final innerPath2 = Path()
      ..moveTo(s - inset2, inset2)
      ..lineTo(inset2, inset2)
      ..lineTo(inset2, s - inset2);
    canvas.drawPath(innerPath2, thinPaint);

    // قوس ربع دائرة زخرفي في الركن
    final arcRect = Rect.fromLTWH(4, 4, s - 8, s - 8);
    canvas.drawArc(arcRect, 0, math.pi / 2, false, thinPaint);

    // شكل ماسي صغير (زخرفة إسلامية) في الركن
    final cx = 10.0;
    final cy = 10.0;
    final diamondPath = Path()
      ..moveTo(cx, cy - 5)
      ..lineTo(cx + 4, cy)
      ..lineTo(cx, cy + 5)
      ..lineTo(cx - 4, cy)
      ..close();
    canvas.drawPath(diamondPath, fillPaint);
    canvas.drawPath(diamondPath, thinPaint);

    // نقاط صغيرة عند نهايات الـ L
    final dotPaint = Paint()
      ..color = _accent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(s - 8, 0), 1.5, dotPaint);
    canvas.drawCircle(Offset(0, 8), 1.5, dotPaint);
    canvas.drawCircle(Offset(8, s - 8), 1.2, dotPaint);
    canvas.drawCircle(Offset(s - 8, 8), 1.2, dotPaint);

    canvas.restore();
  }

  void _drawSideOrnaments(Canvas canvas, Size size) {
    final dotPaint = Paint()
      ..color = _accent.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = _accent.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const margin = 52.0;
    const dotRadius = 2.0;

    // منتصف كل ضلع: نقطة مركزية + خط قصير زخرفي
    final centers = [
      Offset(size.width / 2, margin),
      Offset(size.width / 2, size.height - margin),
      Offset(margin, size.height / 2),
      Offset(size.width - margin, size.height / 2),
    ];
    const lineLen = 16.0;
    for (final c in centers) {
      canvas.drawCircle(c, dotRadius, dotPaint);
      // خط أفقي أو عمودي صغير حسب الموضع
      if (c.dy == margin || c.dy == size.height - margin) {
        canvas.drawLine(Offset(c.dx - lineLen, c.dy), Offset(c.dx + lineLen, c.dy), linePaint);
      } else {
        canvas.drawLine(Offset(c.dx, c.dy - lineLen), Offset(c.dx, c.dy + lineLen), linePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant MushafFramePainter oldDelegate) {
    return oldDelegate.outerColor != outerColor ||
        oldDelegate.innerColor != innerColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.classicMushafStyle != classicMushafStyle;
  }
}
