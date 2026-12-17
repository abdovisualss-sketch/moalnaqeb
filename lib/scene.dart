// عالم "أوضة التحقيق": لوحة وخيوط وورق مثبّت وعناصر ثلاثية الأبعاد
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'core.dart';

const paper = Color(0xFFF2E2BD);
const sticky = Color(0xFFEBC66C);
const thread = Color(0xFFB3261E);

Matrix4 persp(double rx, double ry, [double depth = .0012]) => Matrix4.identity()
  ..setEntry(3, 2, depth)
  ..rotateX(rx)
  ..rotateY(ry);

class Tilt extends StatefulWidget {
  final Widget child;
  final double max;
  const Tilt({super.key, required this.child, this.max = .14});
  @override
  State<Tilt> createState() => _TiltState();
}

class _TiltState extends State<Tilt> {
  Offset p = Offset.zero;
  @override
  Widget build(BuildContext context) => MouseRegion(
        onHover: (e) {
          final s = context.size;
          if (s == null) return;
          setState(() => p = Offset(e.localPosition.dx / s.width * 2 - 1, e.localPosition.dy / s.height * 2 - 1));
        },
        onExit: (_) => setState(() => p = Offset.zero),
        child: TweenAnimationBuilder<Offset>(
          tween: Tween<Offset>(end: p),
          duration: const Duration(milliseconds: 220),
          child: widget.child,
          builder: (_, v, ch) => Transform(alignment: Alignment.center, transform: persp(v.dy * widget.max, -v.dx * widget.max), child: ch),
        ),
      );
}

class Paper extends StatelessWidget {
  final Widget child;
  final Color color;
  final double pad, angle;
  const Paper({super.key, required this.child, this.color = paper, this.pad = 28, this.angle = 0});
  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: angle,
        child: Stack(fit: StackFit.passthrough, clipBehavior: Clip.none, children: [
          Container(
            padding: EdgeInsets.all(pad),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [
                Color.lerp(color, Colors.white, .2)!,
                color,
                Color.lerp(color, C.brown, .14)!,
              ]),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [BoxShadow(color: Th.shadow, blurRadius: 24, offset: const Offset(8, 14))],
            ),
            child: child,
          ),
          const Positioned(top: -8, left: 0, right: 0, child: Center(child: Pin())),
        ]),
      );
}

class Pin extends StatelessWidget {
  const Pin({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: 18,
        height: 18,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(center: Alignment(-.4, -.4), colors: [Color(0xFFFF8A70), thread, Color(0xFF5E0F0B)]),
          boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 6, offset: Offset(3, 5))],
        ),
      );
}

class BoardPainter extends CustomPainter {
  const BoardPainter();
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF19130E));
    final r = math.Random(7);
    final pins = <Offset>[];
    for (var y = 40.0; y < s.height - 100; y += 250) {
      for (var x = 40.0; x < s.width; x += 280) {
        final o = Offset(x + r.nextDouble() * 130, y + r.nextDouble() * 100);
        final w = 70 + r.nextDouble() * 80;
        final rect = Rect.fromLTWH(-w / 2, 0, w, w * (r.nextBool() ? 1.2 : .8));
        c.save();
        c.translate(o.dx, o.dy);
        c.rotate((r.nextDouble() - .5) * .16);
        c.drawRect(rect.shift(const Offset(5, 8)), Paint()..color = Colors.black38);
        c.drawRect(rect, Paint()..color = (r.nextInt(4) == 0 ? sticky : paper).withAlpha(24));
        c.restore();
        pins.add(o);
      }
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = thread.withAlpha(120);
    for (var i = 0; i + 3 < pins.length; i += 2) {
      final a = pins[i], b = pins[i + 3];
      c.drawPath(Path()..moveTo(a.dx, a.dy)..quadraticBezierTo((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + 26, b.dx, b.dy), line);
    }
    for (final p in pins) {
      c.drawCircle(p, 4.5, Paint()..color = thread);
    }
  }

  @override
  bool shouldRepaint(BoardPainter old) => false;
}

class FlyingPapers extends StatefulWidget {
  final Offset drift;
  final double scale, opacity; // على الموبايل: أصغر وأهدى عشان ماتغطيش الكلام
  const FlyingPapers({super.key, this.drift = Offset.zero, this.scale = 1, this.opacity = 1});
  @override
  State<FlyingPapers> createState() => _FlyingState();
}

class _FlyingState extends State<FlyingPapers> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  // x, y, الحجم, الطور
  static const sheets = [(.02, .18, 80.0, 0.0), (.91, .08, 110.0, .35), (.03, .80, 60.0, .6), (.88, .78, 95.0, .8), (.48, .03, 40.0, .2)];
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (_, b) => AnimatedBuilder(
              animation: c,
              builder: (_, __) => Stack(children: [
                for (final s in sheets)
                  Positioned(
                    left: b.maxWidth * s.$1 + widget.drift.dx * s.$3 * .3,
                    top: b.maxHeight * s.$2 + math.sin((c.value + s.$4) * 2 * math.pi) * 18 * widget.scale + widget.drift.dy * s.$3 * .3,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: persp(math.sin((c.value + s.$4) * 2 * math.pi) * .8, math.cos((c.value + s.$4) * 2 * math.pi) * .9)..rotateZ(s.$4 * 3),
                      child: Container(
                        width: s.$3 * widget.scale,
                        height: s.$3 * 1.3 * widget.scale,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [const Color(0xFFFFF3D6).withAlpha((255 * widget.opacity).round()), const Color(0xFFB79B6C).withAlpha((255 * widget.opacity).round())],
                          ),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withAlpha((115 * widget.opacity).round()), blurRadius: 18 * widget.scale, offset: Offset(10, 16) * widget.scale),
                          ],
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      );
}

// مكعب إعراب ثلاثي الأبعاد: يلف وحده ويتسحب بالإيد
class Cube extends StatefulWidget {
  final double s;
  const Cube({super.key, this.s = 90});
  @override
  State<Cube> createState() => _CubeState();
}

class _CubeState extends State<Cube> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
  double drag = 0;
  static const words = ['فاعل', 'مفعول', 'مبتدأ', 'خبر'];
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: GestureDetector(
          onHorizontalDragUpdate: (d) => setState(() => drag -= d.delta.dx * .02),
          child: AnimatedBuilder(
            animation: c,
            builder: (_, __) {
              final faces = [for (var i = 0; i < 4; i++) (i, c.value * 2 * math.pi + drag + i * math.pi / 2)]
                ..sort((a, b) => math.cos(a.$2).compareTo(math.cos(b.$2)));
              return SizedBox.square(
                dimension: widget.s,
                child: Stack(children: [
                  for (final f in faces)
                    if (math.cos(f.$2) > 0)
                      Transform(
                        alignment: Alignment.center,
                        transform: persp(0, f.$2)..translate(0.0, 0.0, -widget.s / 2),
                        child: Container(
                          width: widget.s,
                          height: widget.s,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Color.lerp(const Color(0xFF9A6B35), paper, math.cos(f.$2)),
                            border: Border.all(color: C.brown, width: 2),
                          ),
                          child: Text(words[f.$1], style: disp(widget.s * .27, w: FontWeight.w900)),
                        ),
                      ),
                ]),
              );
            },
          ),
        ),
      );
}

class Stamp extends StatefulWidget {
  final String t;
  final Color color;
  const Stamp(this.t, {super.key, this.color = thread});
  @override
  State<Stamp> createState() => _StampState();
}

// الختم بينزل لما يظهر على الشاشة فعلًا (مش وهو لسه تحت)، وبحجم صغير مايغطّيش اللي حواليه
class _StampState extends State<Stamp> {
  bool _go = false;
  ScrollPosition? _pos;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pos?.removeListener(_check);
    _pos = Scrollable.maybeOf(context)?.position;
    _pos?.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_go || !mounted) return;
    final o = context.findRenderObject();
    if (o is! RenderBox || !o.attached || !o.hasSize) return;
    if (o.localToGlobal(Offset.zero).dy < MediaQuery.sizeOf(context).height * .85) setState(() => _go = true);
  }

  @override
  void dispose() {
    _pos?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 1.6, end: _go ? 1 : 1.6),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInCubic,
        builder: (_, v, ch) => Opacity(
          opacity: _go ? ((1.6 - v) / .6).clamp(0.0, 1.0) : 0,
          child: Transform.rotate(angle: -.14, child: Transform.scale(scale: v, child: ch)),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
          decoration: BoxDecoration(border: Border.all(color: widget.color, width: 4), borderRadius: BorderRadius.circular(10)),
          child: Text(widget.t, style: disp(28, w: FontWeight.w900, c: widget.color)),
        ),
      );
}
