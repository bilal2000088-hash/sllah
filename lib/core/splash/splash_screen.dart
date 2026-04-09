import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../../shared/widgets/bottom_nav_bar.dart';

/// صفحة البداية (سبلاش) — تصميم عصري واحترافي مع تأثيرات حركية.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _pulseController;
  late AnimationController _progressController;
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    _mainController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    )..repeat(reverse: true);
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 2600),
      vsync: this,
    );
    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    )..repeat();

    _mainController.forward();
    _progressController.forward();

    Future.delayed(const Duration(milliseconds: 2800), _goToHome);
  }

  Future<void> _goToHome() async {
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => const MainScaffold(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
    if (mounted) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    _pulseController.dispose();
    _progressController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildModernBackground(),
          _buildGeometricOverlay(),
          _buildDecorativeOrbs(),
          SafeArea(
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _mainController,
                _pulseController,
                _progressController,
                _shimmerController,
              ]),
              builder: (context, _) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 4),
                    _buildAnimatedContent(),
                    const Spacer(flex: 4),
                    _buildProgressSection(),
                    const SizedBox(height: 56),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// خلفية متدرجة عصرية متعددة الطبقات.
  Widget _buildModernBackground() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF062D2F),
            AppColors.primaryDark,
            AppColors.primary,
            const Color(0xFF073638),
          ],
          stops: const [0.0, 0.35, 0.65, 1.0],
        ),
      ),
    );
  }

  /// أشكال هندسية خفيفة للعمق (خطوط / شبكة).
  Widget _buildGeometricOverlay() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _GeometricOverlayPainter(
            progress: Curves.easeOutCubic.transform(
              (_mainController.value * 1.1).clamp(0.0, 1.0),
            ),
          ),
        );
      },
    );
  }

  /// كرات ضوئية ناعمة في الخلفية.
  Widget _buildDecorativeOrbs() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _DecorativeOrbsPainter(
            progress: Curves.easeOutCubic.transform(
              (_mainController.value * 1.2).clamp(0.0, 1.0),
            ),
            pulse: _pulseController.value,
          ),
        );
      },
    );
  }

  Widget _buildAnimatedContent() {
    final logoProgress = Curves.easeOutBack.transform(
      (_mainController.value * 1.8).clamp(0.0, 1.0),
    );
    final titleProgress = Curves.easeOutCubic.transform(
      ((_mainController.value - 0.12) * 2.0).clamp(0.0, 1.0),
    );
    final subtitleProgress = Curves.easeOut.transform(
      ((_mainController.value - 0.32) * 2.2).clamp(0.0, 1.0),
    );

    final logoOpacity = (logoProgress * 1.15).clamp(0.0, 1.0);
    final logoScale = 0.5 + 0.5 * logoProgress;
    final titleOpacity = titleProgress;
    final titleOffset = 24 * (1 - titleProgress);
    final subtitleOpacity = subtitleProgress;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: logoOpacity,
          child: Transform.scale(
            scale: logoScale * (0.985 + 0.03 * _pulseController.value),
            child: _buildLogo(),
          ),
        ),
        const SizedBox(height: 32),
        Transform.translate(
          offset: Offset(0, titleOffset),
          child: Opacity(
            opacity: titleOpacity,
            child: _buildTitle(),
          ),
        ),
        const SizedBox(height: 12),
        Opacity(
          opacity: subtitleOpacity,
          child: _buildSubtitle(),
        ),
      ],
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.2),
            blurRadius: 32,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.22),
              Colors.white.withValues(alpha: 0.08),
            ],
          ),
          border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.mosque_rounded,
            size: 56,
            color: Colors.white.withValues(alpha: 0.98),
          ),
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white,
          Colors.white.withValues(alpha: 0.88),
        ],
      ).createShader(bounds),
      child: Text(
        'مُنادٍ',
        style: GoogleFonts.cairo(
          fontSize: 42,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          height: 1.15,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSubtitle() {
    return Text(
      'Prayer times • Qibla • Quran',
      style: GoogleFonts.outfit(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.8,
        color: Colors.white.withValues(alpha: 0.72),
      ),
    );
  }

  Widget _buildProgressSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 56),
      child: Column(
        children: [
          _buildAnimatedProgressBar(),
          const SizedBox(height: 14),
          Text(
            'جاري التحميل...',
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedProgressBar() {
    final progress = Curves.easeInOutCubic.transform(_progressController.value);
    final shimmer = _shimmerController.value;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 6,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Container(
              width: double.infinity,
              height: 6,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final w = (constraints.maxWidth * progress).clamp(0.0, double.infinity);
                const shimmerWidth = 64.0;
                final shimmerLeft = w > shimmerWidth ? (w - shimmerWidth) * shimmer : 0.0;
                return SizedBox(
                  width: w,
                  child: ClipRect(
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Container(
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              colors: [
                                AppColors.accent.withValues(alpha: 0.95),
                                AppColors.accent,
                                AppColors.accentLight,
                              ],
                              stops: const [0.0, 0.5, 1.0],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.45),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                        if (w > 12)
                          Positioned(
                            left: shimmerLeft,
                            child: Container(
                              width: shimmerWidth,
                              height: 6,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.transparent,
                                    Colors.white.withValues(alpha: 0.45),
                                    Colors.transparent,
                                  ],
                                  stops: const [0.0, 0.5, 1.0],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// رسام الأشكال الهندسية الخلفية.
class _GeometricOverlayPainter extends CustomPainter {
  _GeometricOverlayPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03 * progress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const step = 60.0;
    for (var x = 0.0; x <= size.width + step; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height + step; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GeometricOverlayPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// رسام الكرات الضوئية.
class _DecorativeOrbsPainter extends CustomPainter {
  _DecorativeOrbsPainter({required this.progress, required this.pulse});

  final double progress;
  final double pulse;

  static const _positions = [
    Offset(0.08, 0.2),
    Offset(0.92, 0.28),
    Offset(0.5, 0.82),
    Offset(0.15, 0.65),
    Offset(0.88, 0.72),
  ];
  static const _sizes = [140.0, 90.0, 110.0, 70.0, 85.0];

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _positions.length; i++) {
      final delay = i * 0.1;
      final t = ((progress - delay) / (1.0 - delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final scale = Curves.easeOutCubic.transform(t);
      final breath = 0.92 + 0.08 * (0.5 + 0.5 * (pulse));
      final radius = _sizes[i] * scale * breath;
      final center = Offset(
        size.width * _positions[i].dx,
        size.height * _positions[i].dy,
      );
      final opacity = (0.055 * scale * (1 - progress * 0.4)).clamp(0.0, 0.06);
      final gradient = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: opacity),
          Colors.white.withValues(alpha: opacity * 0.3),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      );
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = gradient.createShader(rect)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DecorativeOrbsPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.pulse != pulse;
  }
}
