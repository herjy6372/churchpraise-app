import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../l10n.dart';

/// 홈 화면 제목 옆에 시즌 인사를 보여 주는 작은 밤하늘 배지.
///
/// - 12월 1일 ~ 12월 25일: 베들레헴 별이 날아와 구유의 아기 예수를 비추는 성탄 애니메이션
/// - 12월 26일 ~ 12월 31일: 불꽃놀이와 함께 다가오는 새해 인사
/// - 1월 1일 ~ 1월 9일: 불꽃놀이와 함께 새해 인사
/// - 그 밖의 기간에는 아무것도 보이지 않는다
enum SeasonKind { christmas, yearEnd, newYear }

class SeasonInfo {
  final SeasonKind kind;

  /// 인사에 쓰는 새해 연도 (성탄 기간에는 다가오는 새해)
  final int newYear;

  /// 배지에서 번갈아 보여 줄 문구
  final List<String> messages;

  /// 배지를 누르면 보여 줄 말씀
  final String verse;

  const SeasonInfo({
    required this.kind,
    required this.newYear,
    required this.messages,
    required this.verse,
  });
}

/// [date]가 인사를 보여 줄 기간이면 그 정보를, 아니면 null
SeasonInfo? seasonFor(DateTime date) {
  final m = date.month;
  final d = date.day;
  if (m == 12 && d <= 25) {
    return SeasonInfo(
      kind: SeasonKind.christmas,
      newYear: date.year + 1,
      messages: ['Merry Christmas', tr('기쁘다 구주 오셨네', 'Joy to the World')],
      verse: tr('오늘 다윗의 동네에 너희를 위하여 구주가 나셨으니 곧 그리스도 주시니라 (누가복음 2:11)', 'For unto you is born this day in the city of David a Saviour, which is Christ the Lord. (Luke 2:11)'),
    );
  }
  if (m == 12) {
    final y = date.year + 1;
    return SeasonInfo(
      kind: SeasonKind.yearEnd,
      newYear: y,
      messages: ['Happy New Year!', tr('한 해 동안 감사했어요', 'Thank you for this year')],
      verse: tr('여호와는 네게 복을 주시고 너를 지키시기를 원하며 (민수기 6:24)', 'The LORD bless thee, and keep thee. (Numbers 6:24)'),
    );
  }
  if (m == 1 && d <= 9) {
    final y = date.year;
    return SeasonInfo(
      kind: SeasonKind.newYear,
      newYear: y,
      messages: ['Happy New Year!', tr('새해 복 많이 받으세요', 'Many blessings to you')],
      verse: tr('여호와는 네게 복을 주시고 너를 지키시기를 원하며 (민수기 6:24)', 'The LORD bless thee, and keep thee. (Numbers 6:24)'),
    );
  }
  return null;
}

/// 좁은 배지에 넣을 수 있게 문구를 가운데에 가장 가까운 띄어쓰기에서 두 줄로 나눈다.
/// (한글이 낱자 단위로 끊기지 않고, 두 줄 길이가 비슷해 글자를 크게 보여 줄 수 있도록)
String twoLines(String m) {
  final mid = m.length / 2;
  int? best;
  for (var i = 0; i < m.length; i++) {
    if (m[i] != ' ') continue;
    if (best == null || (i - mid).abs() <= (best - mid).abs()) best = i;
  }
  if (best == null) return m;
  return '${m.substring(0, best)}\n${m.substring(best + 1)}';
}

class SeasonalGreeting extends StatefulWidget {
  /// 테스트용 날짜 (없으면 오늘)
  final DateTime? now;

  const SeasonalGreeting({super.key, this.now});

  @override
  State<SeasonalGreeting> createState() => _SeasonalGreetingState();
}

class _SeasonalGreetingState extends State<SeasonalGreeting>
    with TickerProviderStateMixin {
  late final DateTime _date = widget.now ?? DateTime.now();

  /// 화면 언어를 바꾸면 문구도 바뀌도록 그때그때 구한다
  SeasonInfo? get _season => seasonFor(_date);

  /// 별이 날아와 구유 위에 멈추고 빛이 내려온다 (그림이 보일 때마다 한 번)
  late final AnimationController _intro;

  /// 계속: 별 반짝임·후광·불꽃놀이
  late final AnimationController _loop;

  /// 문구·그림을 바꾸는 박자
  Timer? _timer;
  int _phase = 0;
  bool _reduceMotion = false;
  bool _compact = false;

  static const _phasePeriod = Duration(milliseconds: 3500);

  static const _textStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w700,
    color: Color(0xFFFFE9A8),
    letterSpacing: 0.2,
    height: 1.15,
    shadows: [Shadow(color: Color(0xAAFFC94D), blurRadius: 6)],
  );

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (_season != null) {
      _timer = Timer.periodic(_phasePeriod, (_) => _nextPhase());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_season == null) return;
    // 접근성 설정에서 애니메이션을 끈 사용자에게는 멈춘 그림만 보여 준다 (문구는 계속 바뀜)
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _intro.value = 1;
      _loop.stop();
      _loop.value = 0.25;
    } else if (!_loop.isAnimating) {
      _intro.forward();
      _loop.repeat();
    }
  }

  void _nextPhase() {
    if (!mounted) return;
    setState(() => _phase++);
    // 좁은 화면에서 그림으로 돌아오면 별이 다시 날아온다
    if (_compact && _showSceneInCompact && !_reduceMotion) {
      _intro.forward(from: 0);
    }
  }

  bool get _showSceneInCompact => _phase.isEven;

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  void _showVerse() {
    final s = _season;
    if (s == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${s.messages.join(' · ')}\n${s.verse}'),
          duration: const Duration(seconds: 5),
        ),
      );
  }

  /// 문구를 한 줄로 쓸 때 필요한 너비
  double _fullWidth(SeasonInfo s, TextScaler scaler) {
    var longest = 0.0;
    for (final m in s.messages) {
      final tp = TextPainter(
        text: TextSpan(text: m, style: _textStyle),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      longest = math.max(longest, tp.width);
      tp.dispose();
    }
    return 4 + 40 + 4 + longest + 12;
  }

  Widget _scene(SeasonInfo s) => SizedBox(
    width: 40,
    height: 30,
    child: CustomPaint(
      painter: s.kind == SeasonKind.christmas
          ? _NativityPainter(intro: _intro, loop: _loop)
          : _FireworksPainter(_loop),
    ),
  );

  Widget _switcher(Widget child) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 600),
    transitionBuilder: (child, anim) => FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.35),
          end: Offset.zero,
        ).animate(anim),
        child: child,
      ),
    ),
    child: child,
  );

  Widget _pill({required Widget child, double? width}) => Container(
    height: 30,
    width: width,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(15),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0A0F2E), Color(0xFF1B2660), Color(0xFF2C2368)],
      ),
      border: Border.all(color: const Color(0x33FFFFFF), width: 0.6),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      alignment: Alignment.center,
      children: [
        // 배지 전체에 반짝이는 작은 별
        Positioned.fill(child: CustomPaint(painter: _TwinklePainter(_loop))),
        child,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = _season;
    if (s == null) return const SizedBox.shrink();
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2);

    return Semantics(
      label: s.messages.join(', '),
      button: true,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _showVerse,
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final full = _fullWidth(s, scaler);
              _compact = constraints.maxWidth < full;

              if (!_compact) {
                // 넓은 화면: 그림 + 한 줄 문구 (문구만 번갈아 바뀜)
                final message = s.messages[_phase % s.messages.length];
                return _pill(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 4),
                      _scene(s),
                      const SizedBox(width: 4),
                      _switcher(
                        Text(
                          message,
                          key: ValueKey(message),
                          maxLines: 1,
                          textScaler: scaler,
                          style: _textStyle,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                  ),
                );
              }

              // 좁은 화면(대부분의 휴대폰): 그림과 두 줄 문구가 번갈아 나온다
              final width = math.min(constraints.maxWidth, 104.0);
              final Widget content;
              if (_showSceneInCompact) {
                content = KeyedSubtree(
                  key: const ValueKey('scene'),
                  child: _scene(s),
                );
              } else {
                final message = s.messages[(_phase ~/ 2) % s.messages.length];
                content = Padding(
                  key: ValueKey(message),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    // 글자가 길면 배지 안에 맞게 줄여서 보여 준다
                    child: Text(
                      twoLines(message),
                      maxLines: 2,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: _textStyle.copyWith(fontSize: 10.5),
                    ),
                  ),
                );
              }
              return _pill(width: width, child: _switcher(content));
            },
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── 그림 ─────────────────────────

/// 배지 곳곳의 작은 별이 서로 다른 박자로 반짝인다
class _TwinklePainter extends CustomPainter {
  final Animation<double> loop;
  _TwinklePainter(this.loop) : super(repaint: loop);

  static const _stars = [
    // x 비율, y 비율, 크기, 위상
    [0.08, 0.20, 0.9, 0.0],
    [0.30, 0.15, 0.7, 0.4],
    [0.46, 0.80, 0.6, 0.7],
    [0.58, 0.22, 0.8, 0.2],
    [0.72, 0.75, 0.7, 0.55],
    [0.84, 0.18, 0.9, 0.85],
    [0.95, 0.62, 0.6, 0.3],
    [0.22, 0.85, 0.6, 0.15],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    for (final s in _stars) {
      final phase = (loop.value + s[3]) * 2 * math.pi;
      final a = 0.25 + 0.6 * (0.5 + 0.5 * math.sin(phase));
      paint.color = Colors.white.withValues(alpha: a);
      canvas.drawCircle(
        Offset(size.width * s[0], size.height * s[1]),
        s[2],
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TwinklePainter old) => false;
}

/// 베들레헴 별이 오른쪽 하늘에서 날아와 구유 위에 멈추고,
/// 빛줄기가 내려와 아기 예수를 비춘 뒤 후광이 은은하게 빛난다.
class _NativityPainter extends CustomPainter {
  final Animation<double> intro;
  final Animation<double> loop;
  _NativityPainter({required this.intro, required this.loop})
    : super(repaint: Listenable.merge([intro, loop]));

  static const _gold = Color(0xFFFFD54F);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = intro.value;
    final pulse = 0.5 + 0.5 * math.sin(loop.value * 2 * math.pi);

    // 1) 별의 이동 (0 ~ 0.55): 오른쪽 위에서 곡선을 그리며 구유 위로
    final travel = Curves.easeOutCubic.transform((t / 0.55).clamp(0.0, 1.0));
    final starEnd = Offset(w * 0.5, h * 0.2);
    const starStart = Offset(44, 1);
    final starPos =
        Offset.lerp(starStart, starEnd, travel)! +
        Offset(0, -4 * math.sin(travel * math.pi));

    // 지나온 자리에 남는 꼬리
    if (travel < 1) {
      final tail = Paint()
        ..shader = LinearGradient(
          colors: [_gold.withValues(alpha: 0), _gold.withValues(alpha: 0.7)],
        ).createShader(Rect.fromPoints(starStart, starPos))
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      final back = Offset.lerp(starStart, starPos, 0.55)!;
      canvas.drawLine(back, starPos, tail);
    }

    // 2) 빛줄기 (0.5 ~ 0.8): 별에서 구유로 부채꼴 빛
    final beam = ((t - 0.5) / 0.3).clamp(0.0, 1.0);
    if (beam > 0) {
      final path = Path()
        ..moveTo(starEnd.dx, starEnd.dy)
        ..lineTo(w * 0.22, h * 0.86)
        ..lineTo(w * 0.78, h * 0.86)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _gold.withValues(alpha: 0.45 * beam),
              _gold.withValues(alpha: 0.05 * beam),
            ],
          ).createShader(Rect.fromLTWH(0, starEnd.dy, w, h - starEnd.dy)),
      );
    }

    // 3) 구유와 아기 예수
    final babyCenter = Offset(w * 0.5, h * 0.7);
    final halo = ((t - 0.7) / 0.3).clamp(0.0, 1.0);
    if (halo > 0) {
      final r = 6.5 + 1.5 * pulse;
      canvas.drawCircle(
        babyCenter,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              _gold.withValues(alpha: 0.75 * halo),
              _gold.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: babyCenter, radius: r)),
      );
    }
    _drawManger(canvas, w, h);
    _drawBaby(canvas, babyCenter);

    // 4) 별 (도착하면 빛살이 천천히 숨 쉬듯 커졌다 작아짐)
    final arrived = travel >= 1;
    final glowR = arrived ? 5.5 + 2.0 * pulse : 4.0;
    canvas.drawCircle(
      starPos,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.9),
            _gold.withValues(alpha: 0.5),
            _gold.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: starPos, radius: glowR)),
    );
    final ray = arrived ? 5.0 + 1.5 * pulse : 4.0;
    _drawStar(
      canvas,
      starPos,
      ray,
      ray * 0.28,
      Paint()..color = const Color(0xFFFFF6D5),
    );
  }

  void _drawStar(Canvas canvas, Offset c, double outer, double inner, Paint p) {
    // 위아래가 긴 네 갈래 별 (베들레헴 별)
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final long = i % 2 == 0;
      final r = long ? (i == 4 ? outer * 1.35 : outer) : inner;
      final pt = c + Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, p);
  }

  void _drawManger(Canvas canvas, double w, double h) {
    final wood = Paint()
      ..color = const Color(0xFFB07A45)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final top = h * 0.74;
    final bottom = h * 0.95;
    // X자 다리
    canvas.drawLine(Offset(w * 0.3, top), Offset(w * 0.4, bottom), wood);
    canvas.drawLine(Offset(w * 0.4, top), Offset(w * 0.3, bottom), wood);
    canvas.drawLine(Offset(w * 0.6, top), Offset(w * 0.7, bottom), wood);
    canvas.drawLine(Offset(w * 0.7, top), Offset(w * 0.6, bottom), wood);
    // 여물통
    final trough = Path()
      ..moveTo(w * 0.26, top - 2)
      ..lineTo(w * 0.74, top - 2)
      ..lineTo(w * 0.68, top + 2.5)
      ..lineTo(w * 0.32, top + 2.5)
      ..close();
    canvas.drawPath(trough, Paint()..color = const Color(0xFF8D5A2B));
    // 지푸라기
    final hay = Paint()
      ..color = const Color(0xFFF2C94C)
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final x = w * (0.28 + i * 0.09);
      canvas.drawLine(
        Offset(x, top - 2),
        Offset(x + (i.isEven ? -1.5 : 1.5), top - 4),
        hay,
      );
    }
  }

  void _drawBaby(Canvas canvas, Offset c) {
    // 강보에 싸인 아기
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + const Offset(1.5, 0),
          width: 9,
          height: 4.6,
        ),
        const Radius.circular(2.3),
      ),
      Paint()..color = const Color(0xFFFFF8E7),
    );
    // 얼굴
    canvas.drawCircle(
      c + const Offset(-3.6, -0.6),
      2.1,
      Paint()..color = const Color(0xFFF6D2B0),
    );
  }

  @override
  bool shouldRepaint(covariant _NativityPainter old) => false;
}

/// 작은 불꽃이 차례로 솟아올라 터진다 (연말·새해)
class _FireworksPainter extends CustomPainter {
  final Animation<double> loop;
  _FireworksPainter(this.loop) : super(repaint: loop);

  static const _bursts = [
    // x 비율, 터지는 높이 비율, 시작 위상, 색
    (0.30, 0.35, 0.0, Color(0xFFFFD54F)),
    (0.70, 0.30, 0.33, Color(0xFFFF8A80)),
    (0.50, 0.45, 0.66, Color(0xFF80DEEA)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (final b in _bursts) {
      final p = (loop.value + 1 - b.$3) % 1.0;
      final center = Offset(w * b.$1, h * b.$2);
      if (p < 0.3) {
        // 솟아오르기
        final k = p / 0.3;
        final y = h - (h - center.dy) * Curves.easeOut.transform(k);
        canvas.drawCircle(
          Offset(center.dx, y),
          0.9,
          Paint()..color = b.$4.withValues(alpha: 0.9),
        );
      } else if (p < 0.85) {
        // 터지기
        final k = (p - 0.3) / 0.55;
        final r = 2 + 9 * Curves.easeOutCubic.transform(k);
        final alpha = (1 - k).clamp(0.0, 1.0);
        final dot = Paint()..color = b.$4.withValues(alpha: alpha);
        for (var i = 0; i < 10; i++) {
          final a = i * 2 * math.pi / 10;
          final pt =
              center +
              Offset(math.cos(a) * r, math.sin(a) * r + 2.5 * k * k); // 살짝 떨어짐
          canvas.drawCircle(pt, 0.9, dot);
        }
        canvas.drawCircle(
          center,
          1.5 * (1 - k),
          Paint()..color = Colors.white.withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FireworksPainter old) => false;
}
