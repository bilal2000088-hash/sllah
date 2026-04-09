import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/qibla_provider.dart';
import '../widgets/qibla_loading_skeleton.dart';

class QiblaScreen extends ConsumerWidget {
  const QiblaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final qiblaAsync = ref.watch(qiblaAngleProvider);
    final headingAsync = ref.watch(compassHeadingProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.qiblaTitle),
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.primary.withValues(alpha: 0.08),
              theme.scaffoldBackgroundColor,
            ],
          ),
        ),
        child: qiblaAsync.when(
          data: (qiblaDirection) {
            if (qiblaDirection == null) {
              return _buildMessage(
                theme,
                l10n.qiblaEnableLocation,
                Icons.location_off_rounded,
              );
            }
            return headingAsync.when(
              data: (heading) {
                if (heading == null) {
                  return _buildMessage(
                    theme,
                    l10n.qiblaCompassUnavailable,
                    Icons.explore_off_rounded,
                  );
                }
                // رأس الإبرة (الطرف المدبّب) يتجه نحو الكعبة: زاوية الدوران بحيث الطرف الحاد يشير لاتجاه القبلة.
                final angle = (qiblaDirection.degrees - heading - 180) * math.pi / 180;
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      _buildAngleChip(context, theme, qiblaDirection.degrees),
                      const SizedBox(height: 28),
                      _buildCompass(context, theme, angle),
                      const SizedBox(height: 28),
                      _buildHintCard(theme, l10n),
                    ],
                  ),
                );
              },
              loading: () => const QiblaLoadingSkeleton(),
              error: (e, _) => _buildMessage(theme, l10n.qiblaError(e), Icons.error_outline_rounded),
            );
          },
          loading: () => const QiblaLoadingSkeleton(),
          error: (e, _) => _buildMessage(theme, l10n.qiblaLocationError(e), Icons.error_outline_rounded),
        ),
      ),
    );
  }

  Widget _buildAngleChip(BuildContext context, ThemeData theme, double degrees) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.18),
            theme.colorScheme.primary.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.explore_rounded, color: theme.colorScheme.primary, size: 22),
          const SizedBox(width: 10),
          Text(
            l10n.qiblaDegreesFromNorth(degrees.toStringAsFixed(0)),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompass(BuildContext context, ThemeData theme, double angle) {
    const size = 320.0;
    const centerSize = 88.0;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.12),
            blurRadius: 40,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(size, size),
            painter: CompassRosePainter(theme: theme),
          ),
          Transform.rotate(
            angle: angle,
            child: CustomPaint(
              size: const Size(size, size),
              painter: QiblaNeedlePainter(theme: theme),
            ),
          ),
          Container(
            width: centerSize,
            height: centerSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.surface,
                  theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.2),
                  blurRadius: 8,
                ),
              ],
            ),
            child: ClipOval(
              child: _KaabaCenter(theme: theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHintCard(ThemeData theme, AppLocalizations l10n) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.navigation_rounded, size: 22, color: AppColors.accent),
          ),
          const SizedBox(width: 14),
          Flexible(
            child: Text(
              l10n.qiblaHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(ThemeData theme, String text, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// مركز البوصلة: صورة الكعبة إن وُجدت، وإلا رسم بديل أنيق.
class _KaabaCenter extends StatelessWidget {
  const _KaabaCenter({required this.theme});

  final ThemeData theme;

  static const String _kaabaAssetPath = 'assets/images/kaaba.png';

  @override
  Widget build(BuildContext context) {
    return Center(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.maxWidth > 0 ? constraints.maxWidth : 88.0;
          return SizedBox(
            width: size,
            height: size,
            child: Image.asset(
              _kaabaAssetPath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => CustomPaint(
                size: Size(size, size),
                painter: const KaabaPlaceholderPainter(),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// رسم بديل للكعبة (مكعب بخط ذهبي) عند عدم توفر الصورة.
class KaabaPlaceholderPainter extends CustomPainter {
  const KaabaPlaceholderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final w = size.width * 0.5;
    final h = size.height * 0.38;

    final rect = Rect.fromCenter(center: center, width: w, height: h);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF2C2C2C),
          const Color(0xFF1A1A1A),
        ],
      ).createShader(rect)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, fillPaint);

    final bandPaint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final bandRect = Rect.fromCenter(
      center: center,
      width: w + 4,
      height: h * 0.36,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bandRect, const Radius.circular(8)),
      bandPaint,
    );

    final strokePaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(rrect, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CompassRosePainter extends CustomPainter {
  CompassRosePainter({required this.theme});

  final ThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 8;

    final outerRing = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          theme.colorScheme.primary.withValues(alpha: 0.25),
          theme.colorScheme.primary.withValues(alpha: 0.08),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius, outerRing);

    final innerFill = Paint()
      ..shader = RadialGradient(
        colors: [
          theme.colorScheme.primary.withValues(alpha: 0.06),
          theme.colorScheme.primary.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, innerFill);

    final innerRing = Paint()
      ..color = theme.colorScheme.primary.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, radius - 4, innerRing);

    const labels = ['N', 'E', 'S', 'W'];
    const angles = [0.0, 90.0, 180.0, 270.0];
    final labelRadius = radius - 28;

    for (var i = 0; i < 4; i++) {
      final rad = angles[i] * math.pi / 180;
      final x = center.dx + labelRadius * math.sin(rad);
      final y = center.dy - labelRadius * math.cos(rad);
      final isNorth = labels[i] == 'N';
      final textStyle = TextStyle(
        color: isNorth ? theme.colorScheme.primary : theme.colorScheme.primary.withValues(alpha: 0.7),
        fontSize: isNorth ? 18 : 14,
        fontWeight: isNorth ? FontWeight.w800 : FontWeight.w600,
        letterSpacing: isNorth ? 0.5 : 0.2,
      );
      final span = TextSpan(text: labels[i], style: textStyle);
      final tp = TextPainter(
        text: span,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }

    final tickPaint = Paint()
      ..color = theme.colorScheme.primary.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    for (var deg = 0; deg < 360; deg += 30) {
      if (deg % 90 == 0) continue;
      final rad = deg * math.pi / 180;
      final innerR = radius - 12;
      final outerR = radius;
      final x1 = center.dx + innerR * math.sin(rad);
      final y1 = center.dy - innerR * math.cos(rad);
      final x2 = center.dx + outerR * math.sin(rad);
      final y2 = center.dy - outerR * math.cos(rad);
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), tickPaint);
    }

    for (var deg = 0; deg < 360; deg += 15) {
      if (deg % 30 == 0) continue;
      final rad = deg * math.pi / 180;
      final innerR = radius - 6;
      final outerR = radius;
      final x1 = center.dx + innerR * math.sin(rad);
      final y1 = center.dy - innerR * math.cos(rad);
      final x2 = center.dx + outerR * math.sin(rad);
      final y2 = center.dy - outerR * math.cos(rad);
      final shortTick = Paint()
        ..color = theme.colorScheme.primary.withValues(alpha: 0.2)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), shortTick);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class QiblaNeedlePainter extends CustomPainter {
  QiblaNeedlePainter({required this.theme});

  final ThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final length = size.shortestSide / 2 - 52;

    // رأس الإبرة (الطرف المدبّب) للأسفل في الإحداثيات المحلية، ليتجه نحو الكعبة بعد الدوران.
    final needlePath = Path()
      ..moveTo(center.dx, center.dy + length)
      ..lineTo(center.dx - 12, center.dy - 16)
      ..lineTo(center.dx - 4, center.dy - 8)
      ..lineTo(center.dx, center.dy - 6)
      ..lineTo(center.dx + 4, center.dy - 8)
      ..lineTo(center.dx + 12, center.dy - 16)
      ..close();

    final shadowPath = Path()
      ..moveTo(center.dx + 1, center.dy + length + 1)
      ..lineTo(center.dx - 11, center.dy - 15)
      ..lineTo(center.dx - 3, center.dy - 7)
      ..lineTo(center.dx + 1, center.dy - 5)
      ..lineTo(center.dx + 5, center.dy - 7)
      ..lineTo(center.dx + 13, center.dy - 15)
      ..close();

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawPath(shadowPath, shadowPaint);

    final needlePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Colors.red.shade400,
          Colors.red.shade600,
          Color.lerp(Colors.red.shade800, Colors.red.shade600, 0.3) ?? Colors.red.shade700,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;
    canvas.drawPath(needlePath, needlePaint);

    final outlinePaint = Paint()
      ..color = Colors.red.shade900.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawPath(needlePath, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
