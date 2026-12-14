// الشخصيات اللطيفة: صورة الطالب + شريط التقدّم اللي الكراكتر بيمشي عليه
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'core.dart';
import 'scene.dart';

// أرقام عربية (٠١٢٣…) عشان الأرقام تبقى موحّدة في كل الصفحات
String arNum(Object n) {
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return '$n'.split('').map((ch) {
    final i = int.tryParse(ch);
    return i == null ? ch : d[i];
  }).join();
}

class BuddyKind {
  final String id, name;
  final Color body, dark, belly, accent, bg;
  const BuddyKind(this.id, this.name, this.body, this.dark, this.belly, this.accent, this.bg);
}

const buddyKinds = [
  BuddyKind('owl', 'البومة', Color(0xFF8A5A33), Color(0xFF6B4423), Color(0xFFF3DDB0), Color(0xFFF2A93B), Color(0xFFFCE3B0)),
  BuddyKind('cat', 'القطة', Color(0xFFF2A65A), Color(0xFFD98638), Color(0xFFFFE8CC), Color(0xFFFFB3A7), Color(0xFFD8EDF5)),
  BuddyKind('bear', 'الدبدوب', Color(0xFFB07A52), Color(0xFF8C5C3A), Color(0xFFEBCFAE), Color(0xFF6B4423), Color(0xFFE0F0D8)),
  BuddyKind('bunny', 'الأرنب', Color(0xFFF1E8DC), Color(0xFFD8CAB8), Color(0xFFFFFFFF), Color(0xFFFFB8C4), Color(0xFFF8DDE6)),
  BuddyKind('chick', 'الكتكوت', Color(0xFFF7D154), Color(0xFFE0B232), Color(0xFFFFF0A6), Color(0xFFF28C28), Color(0xFFDDE8FA)),
  BuddyKind('panda', 'الباندا', Color(0xFFFFFFFF), Color(0xFF2B2B2B), Color(0xFFEDEDED), Color(0xFF2B2B2B), Color(0xFFE4E0F5)),
];

BuddyKind buddyById(String? id) {
  for (final k in buddyKinds) {
    if (k.id == id) return k;
  }
  return buddyKinds.first;
}

// الشخصية اللي اختارها الطالب، ولو لسه ماختارش بنديله واحدة حسب اسمه
String avatarIdOf(AppState s) {
  final a = s.avatar;
  if (a != null && buddyKinds.any((k) => k.id == a)) return a;
  final h = (s.name ?? '').codeUnits.fold<int>(0, (x, y) => x + y);
  return buddyKinds[h % buddyKinds.length].id;
}

// ───────── رسم الشخصية ─────────
class BuddyPainter extends CustomPainter {
  final BuddyKind k;
  final double blink, step;
  final bool open;
  const BuddyPainter(this.k, {this.blink = 0, this.step = 0, this.open = false});

  static const _ink = Color(0xFF2A1E14);

  @override
  void paint(Canvas c, Size size) {
    final s = size.shortestSide;
    Paint fill(Color col) => Paint()..color = col;
    Paint stroke(Color col, double w) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * s;
    void oval(double cx, double cy, double rx, double ry, Color col, [double rot = 0]) {
      c.save();
      c.translate(cx * s, cy * s);
      if (rot != 0) c.rotate(rot);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2 * s, height: ry * 2 * s), fill(col));
      c.restore();
    }

    void tri(List<Offset> p, Color col) {
      final path = Path()
        ..moveTo(p[0].dx * s, p[0].dy * s)
        ..lineTo(p[1].dx * s, p[1].dy * s)
        ..lineTo(p[2].dx * s, p[2].dy * s)
        ..close();
      c.drawPath(path, fill(col));
    }

    void line(double x1, double y1, double x2, double y2, Paint p) => c.drawLine(Offset(x1 * s, y1 * s), Offset(x2 * s, y2 * s), p);

    final id = k.id;

    // الودان (ورا الجسم)
    if (id == 'cat' || id == 'owl') {
      for (final mirror in [false, true]) {
        double fx(double x) => mirror ? 1 - x : x;
        final o = id == 'cat'
            ? [Offset(fx(.19), .44), Offset(fx(.2), .1), Offset(fx(.45), .25)]
            : [Offset(fx(.2), .42), Offset(fx(.22), .12), Offset(fx(.44), .26)];
        tri(o, id == 'cat' ? k.body : k.dark);
        if (id == 'cat') {
          final cx = (o[0].dx + o[1].dx + o[2].dx) / 3;
          final cy = (o[0].dy + o[1].dy + o[2].dy) / 3;
          tri([for (final p in o) Offset(cx + (p.dx - cx) * .5, cy + (p.dy - cy) * .5 + .02)], k.accent);
        }
      }
    }
    if (id == 'bear' || id == 'panda') {
      for (final x in [.24, .76]) {
        oval(x, .27, .105, .105, k.dark);
        if (id == 'bear') oval(x, .28, .055, .055, k.belly);
      }
    }
    if (id == 'bunny') {
      oval(.36, .17, .075, .17, k.body, -.16);
      oval(.36, .18, .038, .12, k.accent, -.16);
      oval(.64, .17, .075, .17, k.body, .16);
      oval(.64, .18, .038, .12, k.accent, .16);
    }

    // الرجلين
    oval(.36, .935 - math.max(0.0, step) * .05, .1, .055, k.dark);
    oval(.64, .935 - math.max(0.0, -step) * .05, .1, .055, k.dark);

    // الجسم + لمعة
    oval(.5, .58, .36, .34, k.body);
    oval(.38, .4, .14, .07, Colors.white.withAlpha(60), -.5);

    // الإيدين
    oval(.15, .7, .055, .1, k.dark, .45 + step * .4);
    oval(.85, .7, .055, .1, k.dark, -.45 - step * .4);

    // البطن
    oval(.5, .72, .21, .17, k.belly);

    if (id == 'chick') {
      oval(.455, .2, .025, .06, k.dark, -.5);
      oval(.5, .2, .025, .06, k.body);
      oval(.545, .2, .025, .06, k.dark, .5);
    }

    // الوش
    final er = id == 'owl' ? .1 : .08;
    const ey = .5;
    if (id == 'panda') {
      oval(.355, ey, .075, .098, k.dark, .4);
      oval(.645, ey, .075, .098, k.dark, -.4);
    }
    if (id == 'owl') {
      oval(.355, ey, .135, .135, k.belly);
      oval(.645, ey, .135, .135, k.belly);
    }
    for (final cx in [.355, .645]) {
      if (blink > .7) {
        line(cx - er * .8, ey, cx + er * .8, ey, stroke(_ink, .014));
      } else {
        final oh = 1 - blink * .9;
        oval(cx, ey, er, er * oh, Colors.white);
        oval(cx, ey + er * .05, er * .55, er * .55 * oh, _ink);
        oval(cx - er * .2, ey - er * .25, er * .2, er * .2 * oh, Colors.white);
      }
    }
    oval(.235, .615, .05, .033, const Color(0x6EFF6F6F));
    oval(.765, .615, .05, .033, const Color(0x6EFF6F6F));

    if (id == 'owl' || id == 'chick') {
      tri(const [Offset(.45, .565), Offset(.55, .565), Offset(.5, .655)], k.accent);
    } else {
      if (id == 'bear' || id == 'panda') {
        oval(.5, .62, .1, .07, id == 'bear' ? k.belly : Colors.white);
        oval(.5, .595, .03, .02, _ink);
      }
      if (id == 'cat') {
        tri(const [Offset(.47, .57), Offset(.53, .57), Offset(.5, .6)], k.accent);
        final w = stroke(k.dark, .01);
        line(.22, .61, .05, .58, w);
        line(.22, .64, .05, .65, w);
        line(.78, .61, .95, .58, w);
        line(.78, .64, .95, .65, w);
      }
      if (id == 'bunny') oval(.5, .585, .025, .018, k.accent);
      if (open) {
        c.drawArc(
          Rect.fromCenter(center: Offset(.5 * s, .63 * s), width: .12 * s, height: .09 * s),
          0,
          math.pi,
          true,
          fill(const Color(0xFF7A2E2E)),
        );
      } else {
        final my = (id == 'bear' || id == 'panda') ? .625 : .62;
        c.drawArc(
          Rect.fromCenter(center: Offset(.5 * s, my * s), width: .12 * s, height: .08 * s),
          .35,
          2.44,
          false,
          stroke(_ink, .014),
        );
      }
    }
  }

  @override
  bool shouldRepaint(BuddyPainter o) => o.k != k || o.blink != blink || o.step != step || o.open != open;
}

// الشخصية نفسها: بتنط وترمش (alive) أو واقفة ساكنة
class Buddy extends StatefulWidget {
  final String id;
  final double size, hop;
  final bool alive, open;
  const Buddy({super.key, required this.id, this.size = 96, this.alive = true, this.hop = .05, this.open = false});
  @override
  State<Buddy> createState() => _BuddyState();
}

class _BuddyState extends State<Buddy> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600));

  @override
  void initState() {
    super.initState();
    if (widget.alive) _c.repeat();
  }

  @override
  void didUpdateWidget(Buddy old) {
    super.didUpdateWidget(old);
    if (widget.alive && !_c.isAnimating) _c.repeat();
    if (!widget.alive && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = buddyById(widget.id);
    final s = widget.size;
    return SizedBox(
      width: s,
      height: s * 1.04,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          final j = widget.alive ? math.sin(t * 3 * math.pi).abs() : 0.0;
          final step = widget.alive ? math.sin(t * 6 * math.pi) : 0.0;
          final b = ((t - .9) / .1).clamp(0.0, 1.0).toDouble();
          final blink = widget.alive ? math.sin(b * math.pi) : 0.0;
          return Stack(clipBehavior: Clip.none, children: [
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: s * .6 * (1 - j * .25),
                height: s * .06,
                decoration: BoxDecoration(color: Colors.black.withAlpha(46), borderRadius: BorderRadius.circular(s)),
              ),
            ),
            Positioned.fill(
              child: Transform.translate(
                offset: Offset(0, -j * s * widget.hop),
                child: CustomPaint(painter: BuddyPainter(k, blink: blink, step: step, open: widget.open)),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

// الصورة الشخصية: دايرة ملوّنة والشخصية جواها
class Avatar extends StatelessWidget {
  final String id;
  final double size;
  final bool alive;
  const Avatar(this.id, {super.key, this.size = 104, this.alive = true});
  @override
  Widget build(BuildContext context) {
    final k = buddyById(id);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: k.bg,
        shape: BoxShape.circle,
        border: Border.all(color: C.amber, width: 3),
        boxShadow: [BoxShadow(color: C.amber.withAlpha(70), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: ClipOval(
        child: Align(alignment: Alignment.bottomCenter, child: Buddy(id: id, size: size * .86, alive: alive, hop: .03)),
      ),
    );
  }
}

// ───────── اختيار الشخصية ─────────
Future<void> showAvatarPicker(BuildContext context) => showDialog<void>(context: context, builder: (_) => const _AvatarDialog());

class _AvatarDialog extends StatefulWidget {
  const _AvatarDialog();
  @override
  State<_AvatarDialog> createState() => _AvatarDialogState();
}

class _AvatarDialogState extends State<_AvatarDialog> {
  late String sel = avatarIdOf(app);
  bool saving = false;

  Future<void> _save() async {
    if (saving) return;
    setState(() => saving = true);
    await app.setAvatar(sel);
    if (mounted) Navigator.of(context).pop();
  }

  Widget _tile(BuddyKind k) {
    final isOn = sel == k.id;
    return Lift(
      dy: -3,
      onTap: () => setState(() => sel = k.id),
      builder: (h) => SizedBox(
        width: 104,
        child: Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: k.bg,
              shape: BoxShape.circle,
              border: Border.all(color: isOn ? C.amber : (h ? C.brown : Colors.transparent), width: isOn ? 4 : 2.5),
              boxShadow: [if (isOn) BoxShadow(color: C.amber.withAlpha(110), blurRadius: 18, offset: const Offset(0, 6))],
            ),
            child: ClipOval(
              child: Align(alignment: Alignment.bottomCenter, child: Buddy(id: k.id, size: 78, alive: isOn, hop: .05)),
            ),
          ),
          const SizedBox(height: 8),
          Text(k.name, style: sans(15, w: isOn ? FontWeight.w900 : FontWeight.w700, c: isOn ? C.ink : C.muted)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = narrow(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Paper(
              pad: n ? 22 : 32,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('اختار شخصيتك', style: disp(28)),
                const SizedBox(height: 6),
                Text('هي اللي هتظهر في حسابك وتمشي معاك على شريط التقدّم.', style: sans(16, c: C.muted)),
                const SizedBox(height: 22),
                Wrap(spacing: 14, runSpacing: 14, alignment: WrapAlignment.center, children: [for (final k in buddyKinds) _tile(k)]),
                const SizedBox(height: 26),
                Row(children: [
                  Expanded(child: Btn(saving ? 'جاري الحفظ...' : 'تمام', _save)),
                  const SizedBox(width: 12),
                  Btn('إلغاء', () => Navigator.of(context).pop(), outline: true),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────── شريط التقدّم: الكراكتر بيمشي عليه لحد المستوى الجاي ─────────
class BuddyProgress extends StatelessWidget {
  final double value;
  final String buddyId;
  final int level;
  final bool onDark;
  const BuddyProgress({super.key, required this.value, required this.buddyId, required this.level, this.onDark = true});

  static const _bs = 64.0, _trackH = 16.0, _flag = 30.0, _height = 134.0;

  static String say(double v) {
    if (v <= 0) return 'يلا نبدأ أول درس!';
    if (v < .35) return 'بداية حلوة، كمّل!';
    if (v < .7) return 'ماشي كويس جدًا!';
    if (v < .95) return 'قربنا من المستوى الجاي!';
    return 'خطوة كمان وناخد المستوى!';
  }

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0).toDouble();
    return LayoutBuilder(builder: (context, bc) {
      final w = bc.maxWidth.isFinite ? bc.maxWidth : 320.0;
      final trackW = w - _flag / 2;
      final bw = math.min(200.0, w);
      return TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: v),
        duration: const Duration(milliseconds: 1500),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) {
          final fillW = trackW * t;
          final bx = (fillW - _bs / 2).clamp(0.0, math.max(0.0, w - _bs)).toDouble();
          final cx = bx + _bs / 2;
          final bubbleX = (cx - bw / 2).clamp(0.0, math.max(0.0, w - bw)).toDouble();
          final tail = (cx - bubbleX).clamp(20.0, math.max(20.0, bw - 20)).toDouble();
          return SizedBox(
            width: double.infinity,
            height: _height,
            child: Stack(clipBehavior: Clip.none, children: [
              // المسار
              PositionedDirectional(
                start: 0,
                end: _flag / 2,
                bottom: 8,
                height: _trackH,
                child: Container(
                  decoration: BoxDecoration(
                    color: onDark ? Colors.white.withAlpha(28) : C.line,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: onDark ? Colors.white24 : Colors.black12),
                  ),
                ),
              ),
              // الجزء المقطوع
              if (fillW > 2)
                PositionedDirectional(
                  start: 0,
                  bottom: 8,
                  height: _trackH,
                  width: fillW,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: AlignmentDirectional.centerStart,
                        end: AlignmentDirectional.centerEnd,
                        colors: [Color(0xFFF7C566), C.amber],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: C.amber.withAlpha(110), blurRadius: 14)],
                    ),
                  ),
                ),
              // علم المستوى الجاي
              PositionedDirectional(
                end: 0,
                bottom: 1,
                child: Tooltip(
                  message: 'المستوى ${arNum(level + 1)}',
                  child: Container(
                    width: _flag,
                    height: _flag,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: C.ink, shape: BoxShape.circle, border: Border.all(color: C.amber, width: 2.5)),
                    child: Text(arNum(level + 1), style: sans(13, w: FontWeight.w900, c: C.amber, h: 1)),
                  ),
                ),
              ),
              // الكراكتر
              PositionedDirectional(
                start: bx,
                bottom: 19,
                child: Buddy(id: buddyId, size: _bs, hop: .12, open: v >= .95),
              ),
              // بالون الكلام
              PositionedDirectional(
                start: bubbleX,
                top: 0,
                child: _Bubble(say(v), bw, tail),
              ),
            ]),
          );
        },
      );
    });
  }
}

class _Bubble extends StatelessWidget {
  final String text;
  final double width, tail;
  const _Bubble(this.text, this.width, this.tail);
  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withAlpha(70), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, textAlign: TextAlign.center, style: sans(13, w: FontWeight.w700))),
          ),
          PositionedDirectional(
            start: tail - 6,
            bottom: -6,
            child: Transform.rotate(angle: math.pi / 4, child: Container(width: 12, height: 12, color: paper)),
          ),
        ]),
      );
}
