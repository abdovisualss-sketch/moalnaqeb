// ألعاب الدرس: مطابقة + ترتيب جمل (المستر بيضيفها من لوحة المستر)
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';
import 'core.dart';
import 'scene.dart';

class GameView extends StatelessWidget {
  final Game? game;
  const GameView(this.game, {super.key});
  @override
  Widget build(BuildContext context) {
    final g = game;
    if (g == null) {
      return Box(
        child: Column(children: [
          Float(child: const Icon(Icons.sports_esports_outlined, size: 64, color: C.amber)),
          const SizedBox(height: 12),
          Text('لعبة هذا الدرس قيد التجهيز', style: disp(24)),
          const SizedBox(height: 6),
          Text('هتظهر هنا لعبة مطابقة أو ترتيب جمل أول ما المستر يضيفها.', textAlign: TextAlign.center, style: sans(16, c: C.muted)),
        ]),
      );
    }
    if (g.type == 'link') return _LinkGame(g);
    return g.type == 'match' ? _MatchGame(g) : _OrderGame(g);
  }
}

// لعبة برابط (مثلًا لعبة عملها المستر في Gemini): بتتفتح في صفحة جديدة
class _LinkGame extends StatelessWidget {
  final Game g;
  const _LinkGame(this.g);

  Future<void> _open(BuildContext context) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(g.items.first), mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank');
    } catch (_) {}
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذّر فتح رابط اللعبة', style: sans(15, w: FontWeight.w700, c: Colors.white))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final host = Uri.tryParse(g.items.first)?.host ?? '';
    return Box(
      child: Column(children: [
        Float(child: const Icon(Icons.sports_esports_rounded, size: 68, color: C.amber)),
        const SizedBox(height: 12),
        Text('لعبة الدرس جاهزة', style: disp(26)),
        const SizedBox(height: 6),
        Text('هتفتح اللعبة في صفحة جديدة. العب وارجع كمّل الدرس.', textAlign: TextAlign.center, style: sans(16, c: C.muted)),
        const SizedBox(height: 22),
        Btn('العب الآن', () => _open(context)),
        if (host.isNotEmpty) ...[
          const SizedBox(height: 14),
          Directionality(textDirection: TextDirection.ltr, child: Text(host, style: sans(13, c: C.muted))),
        ],
      ]),
    );
  }
}

// خلية اختيار بنفس شكل اختيارات الاختبار
class _Cell extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool selected, matched, wrong;
  const _Cell(this.text, {this.onTap, this.selected = false, this.matched = false, this.wrong = false});
  @override
  Widget build(BuildContext context) {
    Color bg = Colors.white, bd = C.line;
    if (matched) {
      bg = const Color(0xFFE4F3E9);
      bd = C.green;
    } else if (wrong) {
      bg = const Color(0xFFFBE6E2);
      bd = C.red;
    } else if (selected) {
      bd = C.amber;
    }
    return Lift(
      dy: (matched || onTap == null) ? 0 : -2,
      onTap: matched ? null : onTap,
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: (h && !matched && !wrong && !selected) ? C.amber : bd, width: selected ? 2.2 : 1.6),
        ),
        child: Row(children: [
          Expanded(child: Text(text, style: sans(16, w: FontWeight.w700))),
          if (matched) const Icon(Icons.check_circle, color: C.green, size: 20),
        ]),
      ),
    );
  }
}

class _MatchGame extends StatefulWidget {
  final Game g;
  const _MatchGame(this.g);
  @override
  State<_MatchGame> createState() => _MatchGameState();
}

class _MatchGameState extends State<_MatchGame> {
  late List<(String, String)> pairs;
  late List<int> order;
  final matched = <int>{};
  int? l, r, wrongL, wrongR;
  int tries = 0;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    pairs = [for (final x in widget.g.items) if (splitPair(x) != null) splitPair(x)!];
    order = List.generate(pairs.length, (i) => i)..shuffle(math.Random());
    matched.clear();
    l = r = wrongL = wrongR = null;
    tries = 0;
  }

  void _check() {
    if (l == null || r == null) return;
    if (l == r) {
      matched.add(l!);
      l = r = null;
    } else {
      tries++;
      wrongL = l;
      wrongR = r;
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        setState(() {
          wrongL = wrongR = null;
          l = r = null;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = pairs.isNotEmpty && matched.length == pairs.length;
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('طابق كل عبارة بما يناسبها', style: disp(22))),
          Text('محاولات خاطئة: $tries', style: sans(14, w: FontWeight.w700, c: C.muted)),
        ]),
        const SizedBox(height: 16),
        if (done)
          Column(children: [
            const SizedBox(height: 8),
            const Stamp('أحسنت', color: C.green),
            const SizedBox(height: 18),
            Btn('العب من جديد', () => setState(_reset)),
          ])
        else
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(children: [
                for (var i = 0; i < pairs.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _Cell(
                      pairs[i].$1,
                      matched: matched.contains(i),
                      selected: l == i,
                      wrong: wrongL == i,
                      onTap: wrongL != null ? null : () => setState(() {
                            l = i;
                            _check();
                          }),
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(children: [
                for (final j in order)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _Cell(
                      pairs[j].$2,
                      matched: matched.contains(j),
                      selected: r == j,
                      wrong: wrongR == j,
                      onTap: wrongR != null ? null : () => setState(() {
                            r = j;
                            _check();
                          }),
                    ),
                  ),
              ]),
            ),
          ]),
      ]),
    );
  }
}

class _OrderGame extends StatefulWidget {
  final Game g;
  const _OrderGame(this.g);
  @override
  State<_OrderGame> createState() => _OrderGameState();
}

class _OrderGameState extends State<_OrderGame> {
  int s = 0;
  late List<String> pool;
  final picked = <int>[]; // أرقام الكلمات المختارة بالترتيب (داخل pool)
  bool? ok; // null = لسه، true = صح، false = غلط
  bool finished = false;

  String get sentence => widget.g.items[s];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final words = sentence.split(RegExp(r'\s+'));
    pool = [...words];
    for (var i = 0; i < 6; i++) {
      pool.shuffle(math.Random());
      if (pool.join(' ') != words.join(' ')) break;
    }
    picked.clear();
    ok = null;
  }

  void _pick(int i) {
    setState(() {
      picked.add(i);
      if (picked.length == pool.length) {
        ok = [for (final k in picked) pool[k]].join(' ') == sentence.split(RegExp(r'\s+')).join(' ');
      }
    });
  }

  Widget _word(String t, {required VoidCallback? on, Color? bg, Color? bd}) => Lift(
        dy: -2,
        onTap: on,
        builder: (h) => AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: bg ?? Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: bd ?? (h ? C.amber : C.line), width: 1.6),
          ),
          child: Text(t, style: sans(17, w: FontWeight.w700)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final total = widget.g.items.length;
    if (finished) {
      return Box(
        child: Column(children: [
          const Stamp('تم حل القضية', color: C.green),
          const SizedBox(height: 18),
          Text('رتّبت كل الجمل صح', style: disp(24)),
          const SizedBox(height: 18),
          Btn('العب من جديد', () => setState(() {
                s = 0;
                finished = false;
                _load();
              })),
        ]),
      );
    }
    final bd = ok == null ? C.line : (ok! ? C.green : C.red);
    final bg = ok == null ? C.cream : (ok! ? const Color(0xFFE4F3E9) : const Color(0xFFFBE6E2));
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('رتّب الكلمات لتكوّن جملة صحيحة', style: disp(22))),
          Text('جملة ${s + 1} من $total', style: sans(14, w: FontWeight.w700, c: C.muted)),
        ]),
        const SizedBox(height: 16),
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18), border: Border.all(color: bd, width: 2)),
          child: picked.isEmpty
              ? Text('اضغط على الكلمات بالترتيب هنا', style: sans(15, c: C.muted))
              : Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final i in picked) _word(pool[i], on: ok == true ? null : () => setState(() {
                        picked.remove(i);
                        ok = null;
                      }), bg: Colors.white, bd: bd),
                ]),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < pool.length; i++)
            if (!picked.contains(i)) _word(pool[i], on: () => _pick(i)),
        ]),
        const SizedBox(height: 18),
        if (ok == false)
          Row(children: [
            Expanded(child: Text('الترتيب غلط، اضغط على أي كلمة علشان تشيلها وجرّب تاني.', style: sans(15, w: FontWeight.w700, c: C.red))),
            Btn('ابدأ من أول', () => setState(() {
                  picked.clear();
                  ok = null;
                }), small: true, outline: true),
          ]),
        if (ok == true)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Btn(s == total - 1 ? 'إنهاء' : 'الجملة التالية', () => setState(() {
                  if (s == total - 1) {
                    finished = true;
                  } else {
                    s++;
                    _load();
                  }
                })),
          ),
      ]),
    );
  }
}
