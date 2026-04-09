import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  static const List<({String ar, String en, int target})> _phrases = [
    (ar: 'سُبْحَانَ اللَّهِ', en: 'SubhanAllah', target: 33),
    (ar: 'الْحَمْدُ لِلَّهِ', en: 'Alhamdulillah', target: 33),
    (ar: 'اللَّهُ أَكْبَرُ', en: 'Allahu Akbar', target: 34),
    (ar: 'اسْتَغْفِرُوا اللَّهَ', en: 'Astaghfiru Allah', target: 33),
  ];

  int _phraseIndex = 0;
  int _count = 0;
  int _totalRounds = 0;
  int _floatingKey = 0;
  final List<({int id, String phrase})> _floatingPhrases = [];

  void _onTap() {
    HapticFeedback.mediumImpact();
    final phrase = _phrases[_phraseIndex].ar;
    setState(() {
      _floatingPhrases.add((id: _floatingKey++, phrase: phrase));
      _count++;
      if (_count >= _phrases[_phraseIndex].target) {
        _count = 0;
        _phraseIndex++;
        if (_phraseIndex >= _phrases.length) {
          _phraseIndex = 0;
          _totalRounds++;
          HapticFeedback.heavyImpact();
        } else {
          HapticFeedback.lightImpact();
        }
      }
    });
  }

  void _removeFloatingPhrase(int id) {
    setState(() {
      _floatingPhrases.removeWhere((e) => e.id == id);
    });
  }

  void _reset() {
    setState(() {
      _phraseIndex = 0;
      _count = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = _phrases[_phraseIndex];
    final target = current.target;

    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tasbeehTitle),
        elevation: 0,
        scrolledUnderElevation: 1,
        actions: [
          if (_count > 0 || _phraseIndex > 0)
            TextButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.refresh_rounded, size: 20),
              label: Text(l10n.tasbeehReset),
            ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.accent.withValues(alpha: 0.06),
                  theme.scaffoldBackgroundColor,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  if (_totalRounds > 0) ...[
                    const SizedBox(height: 12),
                    _RoundsChip(theme: theme, totalRounds: _totalRounds, roundsLabel: l10n.tasbeehRounds(_totalRounds)),
                    const SizedBox(height: 16),
                  ],
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          const SizedBox(height: 8),
                          _PhraseCard(
                            theme: theme,
                            ar: current.ar,
                            en: current.en,
                          ),
                          const SizedBox(height: 24),
                          _MasbahaBeads(
                            theme: theme,
                            count: _count,
                            target: target,
                          ),
                          const SizedBox(height: 28),
                          _PhraseIndicators(
                            theme: theme,
                            phraseIndex: _phraseIndex,
                            phrases: _phrases,
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _TapBead(
                    theme: theme,
                    count: _count,
                    onTap: _onTap,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$_count / $target',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      l10n.tasbeehTapToCount,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final item in _floatingPhrases)
            _FloatingPhrase(
              key: ValueKey(item.id),
              phrase: item.phrase,
              theme: theme,
              onComplete: () => _removeFloatingPhrase(item.id),
            ),
        ],
      ),
    );
  }
}

/// جملة التسبيح تظهر من الزر وتصعد للأعلى وتختفي تدريجياً.
class _FloatingPhrase extends StatefulWidget {
  const _FloatingPhrase({
    required this.phrase,
    required this.theme,
    required this.onComplete,
    super.key,
  });

  final String phrase;
  final ThemeData theme;
  final VoidCallback onComplete;

  @override
  State<_FloatingPhrase> createState() => _FloatingPhraseState();
}

class _FloatingPhraseState extends State<_FloatingPhrase>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _offsetAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    );
    _offsetAnimation = Tween<double>(begin: 0, end: -120).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 15),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 45),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.linear));
    _controller.forward().then((_) {
      if (mounted) widget.onComplete();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 200,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Transform.translate(
              offset: Offset(0, _offsetAnimation.value),
              child: Opacity(
                opacity: _opacityAnimation.value,
                child: Center(
                  child: Text(
                    widget.phrase,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                      shadows: [
                        Shadow(
                          color: theme.colorScheme.primary.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RoundsChip extends StatelessWidget {
  const _RoundsChip({required this.theme, required this.totalRounds, required this.roundsLabel});

  final ThemeData theme;
  final int totalRounds;
  final String roundsLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
              color: theme.colorScheme.primary.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              roundsLabel,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhraseCard extends StatelessWidget {
  const _PhraseCard({required this.theme, required this.ar, required this.en});

  final ThemeData theme;
  final String ar;
  final String en;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            ar,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.5,
              color: theme.colorScheme.primary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            en,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

/// حبات المسبحة على شكل قوس مع تأثيرات حركية (نبض للحبة الحالية، بوب عند الامتلاء).
class _MasbahaBeads extends StatefulWidget {
  const _MasbahaBeads({
    required this.theme,
    required this.count,
    required this.target,
  });

  final ThemeData theme;
  final int count;
  final int target;

  @override
  State<_MasbahaBeads> createState() => _MasbahaBeadsState();
}

class _MasbahaBeadsState extends State<_MasbahaBeads>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _popController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _popController = AnimationController(
      duration: const Duration(milliseconds: 180),
      vsync: this,
    );
    _popController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _popController.reset();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _MasbahaBeads oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count > oldWidget.count && widget.count > 0) {
      _popController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _popController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final count = widget.count;
    final target = widget.target;
    final availableWidth = MediaQuery.sizeOf(context).width - 40;
    const ovalRatio = 1.5;
    final spacing = 4.0;
    final maxBeadWidth = (availableWidth + spacing) / target - spacing;
    final beadWidth = math.min(22.0, maxBeadWidth);
    final beadHeight = beadWidth / ovalRatio;
    const arcHeight = 56.0;
    final primary = theme.colorScheme.primary;
    final accent = AppColors.accent;

    return SizedBox(
      height: arcHeight + beadHeight * 2,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layoutWidth = constraints.maxWidth;
          final totalWidth = (target * (beadWidth + spacing)) - spacing;
          final startX =
              (layoutWidth - totalWidth) / 2 + beadWidth / 2 + spacing / 2;

          return AnimatedBuilder(
            animation: Listenable.merge([_pulseController, _popController]),
            builder: (context, _) {
              return CustomPaint(
                size: Size(layoutWidth, arcHeight + beadHeight * 2),
                painter: _MasbahaBeadsPainter(
                  count: count,
                  target: target,
                  beadWidth: beadWidth,
                  beadHeight: beadHeight,
                  spacing: spacing,
                  startX: startX,
                  arcHeight: arcHeight,
                  filledColor: primary,
                  accentColor: accent,
                  unfilledColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                  pulseValue: _pulseController.value,
                  popValue: _popController.value,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _MasbahaBeadsPainter extends CustomPainter {
  _MasbahaBeadsPainter({
    required this.count,
    required this.target,
    required this.beadWidth,
    required this.beadHeight,
    required this.spacing,
    required this.startX,
    required this.arcHeight,
    required this.filledColor,
    required this.accentColor,
    required this.unfilledColor,
    this.pulseValue = 0.0,
    this.popValue = 0.0,
  });

  final int count;
  final int target;
  final double beadWidth;
  final double beadHeight;
  final double spacing;
  final double startX;
  final double arcHeight;
  final Color filledColor;
  final Color accentColor;
  final Color unfilledColor;
  final double pulseValue;
  final double popValue;

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;

    final centers = <Offset>[];
    for (var i = 0; i < target; i++) {
      final t = target > 1 ? i / (target - 1) : 0.0;
      final x = startX + i * (beadWidth + spacing);
      final y = centerY - arcHeight * 0.5 * math.sin(t * math.pi);
      centers.add(Offset(x, y));
    }

    final linePaint = Paint()
      ..color = filledColor.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < target - 1; i++) {
      canvas.drawLine(centers[i], centers[i + 1], linePaint);
    }

    for (var i = 0; i < target; i++) {
      final x = centers[i].dx;
      final y = centers[i].dy;

      final isFilled = i < count;
      final isCurrent = i == count && count < target;
      final isJustFilled = i == count - 1 && count > 0;

      double scale = 1.0;
      if (isCurrent) {
        scale = 1.0 + 0.12 * (0.5 + 0.5 * math.sin(pulseValue * math.pi));
      } else if (isJustFilled) {
        scale = 1.0 + 0.22 * math.sin(popValue * math.pi);
      }

      canvas.save();
      canvas.translate(x, y);
      canvas.scale(scale);
      canvas.translate(-x, -y);

      _drawBead(canvas, Offset(x, y), isFilled, isCurrent);
      canvas.restore();
    }
  }

  void _drawBead(Canvas canvas, Offset center, bool isFilled, bool isCurrent) {
    final rect = Rect.fromCenter(
      center: center,
      width: beadWidth,
      height: beadHeight,
    );

    if (isFilled) {
      final baseGradient = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.95,
          colors: [
            filledColor.withValues(alpha: 0.95),
            filledColor,
            filledColor.withValues(alpha: 0.75),
            filledColor.withValues(alpha: 0.5),
          ],
          stops: const [0.0, 0.4, 0.75, 1.0],
        ).createShader(rect)
        ..style = PaintingStyle.fill;
      canvas.drawOval(rect, baseGradient);

      final highlightGradient = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.5, -0.6),
          radius: 0.5,
          colors: [
            Colors.white.withValues(alpha: 0.5),
            Colors.white.withValues(alpha: 0.12),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(rect)
        ..style = PaintingStyle.fill;
      canvas.drawOval(rect, highlightGradient);

      final borderPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            filledColor.withValues(alpha: 0.9),
            filledColor.withValues(alpha: 0.5),
          ],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawOval(rect, borderPaint);
    } else {
      final unfilledGradient = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          radius: 0.9,
          colors: [
            unfilledColor.withValues(alpha: 0.5),
            unfilledColor,
          ],
          stops: const [0.0, 1.0],
        ).createShader(rect)
        ..style = PaintingStyle.fill;
      canvas.drawOval(rect, unfilledGradient);

      final ringPaint = Paint()
        ..color = unfilledColor.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawOval(rect, ringPaint);
    }

    if (isCurrent) {
      final margin = 1.5;
      final glowRect = rect.inflate(margin + 2);
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.35 + 0.25 * pulseValue)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawOval(glowRect, glowPaint);
      final ringRect = rect.inflate(margin);
      final ringAccent = Paint()
        ..color = accentColor.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      canvas.drawOval(ringRect, ringAccent);
    }
  }

  @override
  bool shouldRepaint(covariant _MasbahaBeadsPainter oldDelegate) {
    return oldDelegate.count != count ||
        oldDelegate.target != target ||
        oldDelegate.beadWidth != beadWidth ||
        oldDelegate.beadHeight != beadHeight ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.popValue != popValue;
  }
}

/// الحبة الكبيرة (حبة الإمام) للضغط عليها للعد — مع تأثير اهتزاز ونبض.
class _TapBead extends StatefulWidget {
  const _TapBead({
    required this.theme,
    required this.count,
    required this.onTap,
  });

  final ThemeData theme;
  final int count;
  final VoidCallback onTap;

  @override
  State<_TapBead> createState() => _TapBeadState();
}

class _TapBeadState extends State<_TapBead> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 120),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTap() {
    widget.onTap();
    _controller.forward();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _controller.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;

    return GestureDetector(
      onTap: _onTap,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primary,
                theme.colorScheme.primary.withValues(alpha: 0.85),
                theme.colorScheme.primary.withValues(alpha: 0.75),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withValues(alpha: 0.4),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.25),
                blurRadius: 0,
                offset: const Offset(-2, -2),
              ),
            ],
          ),
          child: Center(
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35),
                  width: 2,
                ),
              ),
              child: Center(
                child: Text(
                  '${widget.count}',
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        offset: const Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhraseIndicators extends StatelessWidget {
  const _PhraseIndicators({
    required this.theme,
    required this.phraseIndex,
    required this.phrases,
  });

  final ThemeData theme;
  final int phraseIndex;
  final List<({String ar, String en, int target})> phrases;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(phrases.length, (i) {
        final isActive = i == phraseIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 6),
          width: isActive ? 28 : 12,
          height: 12,
          decoration: BoxDecoration(
            color: isActive
                ? theme.colorScheme.primary
                : theme.colorScheme.primary.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(6),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.4),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }
}
