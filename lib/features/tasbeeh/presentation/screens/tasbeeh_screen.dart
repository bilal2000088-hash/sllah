import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/shared_preferences_provider.dart';
import '../../../prayer_times/presentation/widgets/prayer_visuals.dart';

/// خامة حبات المسبحة: ألوان الضوء والوسط والظل.
class BeadMaterial {
  const BeadMaterial({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.light,
    required this.base,
    required this.dark,
    this.translucent = false,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final Color light;
  final Color base;
  final Color dark;

  /// الكهرمان شفاف قليلاً: يتوهج من الداخل بدل لمعة سطحية فقط.
  final bool translucent;

  static const all = [
    BeadMaterial(
      id: 'amber',
      nameAr: 'كهرمان',
      nameEn: 'Amber',
      light: Color(0xFFFFD27A),
      base: Color(0xFFE08A1E),
      dark: Color(0xFF7A3B05),
      translucent: true,
    ),
    BeadMaterial(
      id: 'wood',
      nameAr: 'خشب صندل',
      nameEn: 'Sandalwood',
      light: Color(0xFFC9935C),
      base: Color(0xFF8B5A2B),
      dark: Color(0xFF3E2410),
    ),
    BeadMaterial(
      id: 'turquoise',
      nameAr: 'فيروز',
      nameEn: 'Turquoise',
      light: Color(0xFFA8F0E4),
      base: Color(0xFF22A99C),
      dark: Color(0xFF0B524B),
    ),
    BeadMaterial(
      id: 'pearl',
      nameAr: 'لؤلؤ',
      nameEn: 'Pearl',
      light: Color(0xFFFFFFFF),
      base: Color(0xFFEDE6D8),
      dark: Color(0xFFA99F8C),
    ),
    BeadMaterial(
      id: 'onyx',
      nameAr: 'عقيق أسود',
      nameEn: 'Black onyx',
      light: Color(0xFF9A9AA6),
      base: Color(0xFF2A2A30),
      dark: Color(0xFF050507),
    ),
  ];

  static BeadMaterial byId(String? id) =>
      all.firstWhere((m) => m.id == id, orElse: () => all.first);
}

const _kMaterialKey = 'tasbeeh_material';
const _kTotalKey = 'tasbeeh_total';

class TasbeehScreen extends ConsumerStatefulWidget {
  const TasbeehScreen({super.key});

  @override
  ConsumerState<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends ConsumerState<TasbeehScreen> {
  static const List<({String ar, String en, int target})> _phrases = [
    (ar: 'سُبْحَانَ اللَّهِ', en: 'SubhanAllah', target: 33),
    (ar: 'الْحَمْدُ لِلَّهِ', en: 'Alhamdulillah', target: 33),
    (ar: 'اللَّهُ أَكْبَرُ', en: 'Allahu Akbar', target: 34),
    (ar: 'أَسْتَغْفِرُ اللَّهَ', en: 'Astaghfirullah', target: 33),
  ];

  int _phraseIndex = 0;
  int _count = 0;
  int _totalRounds = 0;
  int _total = 0;
  late BeadMaterial _material;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _material = BeadMaterial.byId(prefs.getString(_kMaterialKey));
    _total = prefs.getInt(_kTotalKey) ?? 0;
  }

  void _count1() {
    HapticFeedback.selectionClick();
    SystemSound.play(SystemSoundType.click);
    setState(() {
      _count++;
      _total++;
      if (_count >= _phrases[_phraseIndex].target) {
        _count = 0;
        _phraseIndex++;
        if (_phraseIndex >= _phrases.length) {
          _phraseIndex = 0;
          _totalRounds++;
        }
        HapticFeedback.heavyImpact();
      }
    });
    ref.read(sharedPreferencesProvider).setInt(_kTotalKey, _total);
  }

  void _reset() {
    HapticFeedback.mediumImpact();
    setState(() {
      _phraseIndex = 0;
      _count = 0;
    });
  }

  Future<void> _pickMaterial() async {
    final picked = await showModalBottomSheet<BeadMaterial>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final m in BeadMaterial.all)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(sheetContext).pop(m),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CustomPaint(
                          size: const Size(52, 52),
                          painter: _SingleBeadPainter(m, selected: m.id == _material.id),
                        ),
                        const SizedBox(height: 6),
                        Text(trText(context, m.nameAr, m.nameEn)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) return;
    setState(() => _material = picked);
    await ref.read(sharedPreferencesProvider).setString(_kMaterialKey, picked.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = _phrases[_phraseIndex];
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tasbeehTitle),
        actions: [
          IconButton(
            tooltip: trText(context, 'خامة المسبحة', 'Bead style'),
            onPressed: _pickMaterial,
            icon: const Icon(Icons.palette_outlined),
          ),
          if (_count > 0 || _phraseIndex > 0)
            IconButton(
              tooltip: l10n.tasbeehReset,
              onPressed: _reset,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: _PhraseCard(theme: theme, ar: current.ar, en: current.en),
            ),
            const SizedBox(height: 12),
            _PhraseIndicators(theme: theme, phraseIndex: _phraseIndex, phrases: _phrases),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _Misbaha(
                      count: _count,
                      target: current.target,
                      material: _material,
                      onCount: _count1,
                    ),
                  ),
                  // العدّاد في وسط حلقة المسبحة.
                  Align(
                    alignment: const Alignment(0, -0.1),
                    child: IgnorePointer(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 160),
                            transitionBuilder: (child, anim) => ScaleTransition(
                              scale: Tween(begin: 0.85, end: 1.0).animate(anim),
                              child: child,
                            ),
                            child: Text(
                              '$_count',
                              key: ValueKey('$_phraseIndex-$_count'),
                              style: theme.textTheme.displayLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: scheme.primary,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '/ ${current.target}',
                            style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tasbeehTapToCount,
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  if (_totalRounds > 0) ...[
                    _Pill(icon: Icons.check_circle_rounded, text: l10n.tasbeehRounds(_totalRounds)),
                    const SizedBox(width: 8),
                  ],
                  _Pill(
                    icon: Icons.all_inclusive_rounded,
                    text: '${trText(context, 'المجموع', 'Total')} $_total',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// المسبحة: حبات على خيط بيضاوي، الإمام والشرابة في الأسفل.
/// الحبات غير المعدودة على اليمين، والمعدودة على اليسار؛ كل عدّة تنقل حبة من أعلى اليمين
/// فوق الخيط إلى اليسار لتنزلق حتى تستقر، كما في المسبحة الحقيقية.
class _Misbaha extends StatefulWidget {
  const _Misbaha({
    required this.count,
    required this.target,
    required this.material,
    required this.onCount,
  });

  final int count;
  final int target;
  final BeadMaterial material;
  final VoidCallback onCount;

  @override
  State<_Misbaha> createState() => _MisbahaState();
}

class _MisbahaState extends State<_Misbaha> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  /// موضع كل حبة كنسبة من «مقعدها» المستهدف: [from] → [to] (انظر [_slotC]).
  List<double> _from = [];
  List<double> _to = [];
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  List<double> _currentPositions() {
    final t = Curves.easeOutCubic.transform(_anim.value);
    return [
      for (var i = 0; i < _to.length; i++)
        i < _from.length ? _from[i] + (_to[i] - _from[i]) * t : _to[i],
    ];
  }

  @override
  void didUpdateWidget(covariant _Misbaha old) {
    super.didUpdateWidget(old);
    if (old.count != widget.count || old.target != widget.target) {
      final geo = _LoopGeometry.of(_size, widget.target);
      if (geo == null) return;
      final now = _currentPositions();
      final targets = geo.targets(widget.count);
      _from = [for (var i = 0; i < targets.length; i++) i < now.length ? now[i] : targets[i]];
      _to = targets;
      // إعادة كل الحبات (نهاية الذكر) أبطأ قليلاً لتظهر انزلاقها معاً.
      _anim.duration = Duration(milliseconds: widget.count == 0 ? 650 : 320);
      _anim.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (size != _size || _to.length != widget.target) {
          _size = size;
          final geo = _LoopGeometry.of(size, widget.target);
          _to = geo?.targets(widget.count) ?? [];
          _from = List.of(_to);
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onCount,
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) > 150) widget.onCount();
          },
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, _) => CustomPaint(
              size: size,
              painter: _MisbahaPainter(
                positions: _currentPositions(),
                target: widget.target,
                material: widget.material,
                movingIndex: _anim.isAnimating && widget.count > 0 ? widget.count - 1 : -1,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// هندسة الخيط البيضاوي: الموضع على الخيط بقيمة c من 0 إلى L
/// (0 = أسفل عند الإمام، L/2 = الأعلى، تزداد مع اتجاه اليمين صعوداً ثم اليسار نزولاً).
class _LoopGeometry {
  _LoopGeometry._(this.center, this.rx, this.ry, this.beadD, this.imamLen, this._table, this.half, this.n);

  final Offset center;
  final double rx;
  final double ry;
  final double beadD;
  final double imamLen;
  final List<double> _table; // طول القوس التراكمي لنصف القطع (0..π)
  final double half;
  final int n;

  static const int _samples = 240;

  static _LoopGeometry? of(Size size, int n) {
    if (size.width < 50 || size.height < 80) return null;
    final rx = math.max(40.0, size.width / 2 - 26);
    final ry = math.max(50.0, (size.height - 64) / 2);
    final center = Offset(size.width / 2, ry + 14);
    final table = <double>[0];
    var prev = _rawPoint(center, rx, ry, 0);
    for (var i = 1; i <= _samples; i++) {
      final p = _rawPoint(center, rx, ry, math.pi * i / _samples);
      table.add(table.last + (p - prev).distance);
      prev = p;
    }
    final half = table.last;
    // كل الحبات قد تجتمع في جهة واحدة، فنترك مكاناً للإمام وفراغاً صغيراً في الأعلى.
    final beadD = math.min(30.0, half / (n + 2.8));
    return _LoopGeometry._(center, rx, ry, beadD, beadD * 1.5, table, half, n);
  }

  static Offset _rawPoint(Offset c, double rx, double ry, double theta) =>
      Offset(c.dx + rx * math.sin(theta), c.dy + ry * math.cos(theta));

  double get length => half * 2;

  /// أول موضع لحبة بعد الإمام.
  double get _start => imamLen / 2 + beadD * 0.62;

  /// الموضع المستهدف لكل حبة: المعدودة (i < count) على اليسار من الأسفل،
  /// والباقية على اليمين مرتبة بحيث تكون الحبة التالية في الأعلى.
  List<double> targets(int count) {
    return [
      for (var i = 0; i < n; i++)
        i < count ? length - (_start + i * beadD) : _start + (n - 1 - i) * beadD,
    ];
  }

  /// نقطة واتجاه المماس عند الموضع c.
  (Offset, double) pointAt(double c) {
    var cc = c % length;
    if (cc < 0) cc += length;
    final leftSide = cc > half;
    final s = leftSide ? length - cc : cc;
    var lo = 0, hi = _samples;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_table[mid] < s) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    final i = math.max(1, lo);
    final seg = _table[i] - _table[i - 1];
    final f = seg == 0 ? 0.0 : (s - _table[i - 1]) / seg;
    final theta = math.pi * (i - 1 + f) / _samples;
    var p = _rawPoint(center, rx, ry, theta);
    if (leftSide) p = Offset(2 * center.dx - p.dx, p.dy);
    final angle = math.atan2(-ry * math.sin(theta), (leftSide ? -1 : 1) * rx * math.cos(theta));
    return (p, angle);
  }
}

class _MisbahaPainter extends CustomPainter {
  _MisbahaPainter({
    required this.positions,
    required this.target,
    required this.material,
    required this.movingIndex,
  });

  final List<double> positions;
  final int target;
  final BeadMaterial material;
  final int movingIndex;

  static const _gold = Color(0xFFD8B46A);
  static const _goldDark = Color(0xFF8C6A2A);

  @override
  void paint(Canvas canvas, Size size) {
    final geo = _LoopGeometry.of(size, target);
    if (geo == null) return;
    final bottom = geo.pointAt(0).$1;

    // ظل خفيف تحت المسبحة.
    canvas.drawOval(
      Rect.fromCenter(center: geo.center + Offset(0, geo.ry * 0.15), width: geo.rx * 2.1, height: geo.ry * 2.2),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.06)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
    );

    _drawTassel(canvas, bottom + Offset(0, geo.imamLen * 0.55), geo.beadD);

    // الخيط.
    final cord = Path();
    for (var i = 0; i <= 120; i++) {
      final p = geo.pointAt(geo.length * i / 120).$1;
      i == 0 ? cord.moveTo(p.dx, p.dy) : cord.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      cord,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, geo.beadD * 0.08)
        ..color = _goldDark.withValues(alpha: 0.55),
    );

    // الحبات: الحبة المتحركة تُرسم أخيراً لتظهر فوق جاراتها.
    final order = [for (var i = 0; i < positions.length; i++) if (i != movingIndex) i];
    if (movingIndex >= 0 && movingIndex < positions.length) order.add(movingIndex);
    for (final i in order) {
      final (p, angle) = geo.pointAt(positions[i]);
      // الفاصلتان بعد الحبة 11 و 22 بلون ذهبي كما في المسابح التقليدية.
      final separator = target >= 33 && (i == 10 || i == 21);
      _drawBead(canvas, p, angle, geo.beadD * 0.5, separator: separator, lifted: i == movingIndex);
    }

    _drawImam(canvas, bottom, geo.beadD, geo.imamLen);
  }

  void _drawBead(Canvas canvas, Offset c, double angle, double r,
      {required bool separator, required bool lifted}) {
    final light = separator ? const Color(0xFFFFF1C4) : material.light;
    final base = separator ? _gold : material.base;
    final dark = separator ? _goldDark : material.dark;
    if (lifted) r *= 1.12;

    canvas.drawCircle(
      c + Offset(r * 0.18, r * 0.3),
      r * 1.02,
      Paint()
        ..color = Colors.black.withValues(alpha: lifted ? 0.28 : 0.2)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.35),
    );

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    // الحبة بيضاوية قليلاً على امتداد الخيط.
    final rect = Rect.fromCenter(center: Offset.zero, width: r * 2.08, height: r * 1.92);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          radius: 0.95,
          colors: [light, base, dark],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );
    if (material.translucent && !separator) {
      // توهج داخلي للكهرمان.
      canvas.drawOval(
        rect.deflate(r * 0.35),
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.25, 0.35),
            colors: [light.withValues(alpha: 0.55), Colors.transparent],
          ).createShader(rect.deflate(r * 0.35)),
      );
    }
    canvas.restore();

    // لمعة الضوء.
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(-r * 0.32, -r * 0.4), width: r * 0.62, height: r * 0.4),
      Paint()..color = Colors.white.withValues(alpha: separator ? 0.75 : 0.6),
    );
    canvas.drawCircle(
      c + Offset(r * 0.38, r * 0.42),
      r * 0.14,
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );
  }

  void _drawImam(Canvas canvas, Offset c, double d, double len) {
    final w = d * 0.95;
    final rect = Rect.fromCenter(center: c + Offset(0, len * 0.1), width: w, height: len);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.shift(const Offset(2, 3)), Radius.circular(w / 2)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, d * 0.2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(w / 2)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [material.light, material.base, material.dark],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(rect),
    );
    // طوقان ذهبيان.
    for (final y in [rect.top + len * 0.18, rect.bottom - len * 0.12]) {
      final band = Rect.fromCenter(center: Offset(c.dx, y), width: w * 1.02, height: len * 0.09);
      canvas.drawRRect(
        RRect.fromRectAndRadius(band, Radius.circular(band.height / 2)),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFFF1C4), _gold, _goldDark],
          ).createShader(band),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left + w * 0.18, rect.top + len * 0.26, w * 0.16, len * 0.45),
        Radius.circular(w * 0.08),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
  }

  void _drawTassel(Canvas canvas, Offset top, double d) {
    final len = d * 3.4;
    final cap = Rect.fromCenter(center: top + Offset(0, d * 0.35), width: d * 0.7, height: d * 0.55);
    final thread = Paint()
      ..strokeWidth = math.max(1.0, d * 0.06)
      ..strokeCap = StrokeCap.round;
    for (var i = -6; i <= 6; i++) {
      final spread = i * d * 0.075;
      thread.color = Color.lerp(_goldDark, _gold, (i + 6) / 12 * 0.8 + 0.1)!;
      canvas.drawLine(
        cap.bottomCenter + Offset(spread * 0.4, -2),
        cap.bottomCenter + Offset(spread, len),
        thread,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(cap, Radius.circular(d * 0.2)),
      Paint()
        ..shader = const LinearGradient(colors: [Color(0xFFFFF1C4), _gold, _goldDark])
            .createShader(cap),
    );
  }

  @override
  bool shouldRepaint(covariant _MisbahaPainter old) =>
      old.positions != positions || old.material != material || old.target != target;
}

/// حبة واحدة لمعاينة الخامة في قائمة الاختيار.
class _SingleBeadPainter extends CustomPainter {
  _SingleBeadPainter(this.material, {required this.selected});

  final BeadMaterial material;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.38;
    if (selected) {
      canvas.drawCircle(
        c,
        r + 5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = AppColors.primary,
      );
    }
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          radius: 0.95,
          colors: [material.light, material.base, material.dark],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(-r * 0.32, -r * 0.4), width: r * 0.62, height: r * 0.4),
      Paint()..color = Colors.white.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(covariant _SingleBeadPainter old) =>
      old.material != material || old.selected != selected;
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 4),
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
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
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Container(
        key: ValueKey(ar),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.heroMid, AppColors.heroEnd],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Text(
              ar,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.5,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              en,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.75)),
            ),
          ],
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
        final isDone = i < phraseIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 28 : 10,
          height: 10,
          decoration: BoxDecoration(
            color: isActive || isDone
                ? theme.colorScheme.primary
                : theme.colorScheme.primary.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(5),
          ),
        );
      }),
    );
  }
}
