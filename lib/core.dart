import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'config.dart';
import 'data.dart';
import 'i18n.dart';
import 'prefs.dart';
import 'scene.dart';

export 'data.dart';
export 'i18n.dart';
export 'prefs.dart';

class C {
  static const ink = Color(0xFF14110F);
  static const ink2 = Color(0xFF2A1E14);
  static const cream = Color(0xFFF7F1E6);
  static const amber = Color(0xFFE8A33D);
  static const brown = Color(0xFF7A4A1E);
  static const muted = Color(0xFF6B5E52);
  static const line = Color(0xFFE6DACA);
  static const green = Color(0xFF3F8F5B);
  static const red = Color(0xFFC0483A);
}

// ألوان بتتغيّر مع الوضع (داكن/فاتح). الوضع الداكن = الشكل الأصلي بالظبط.
// بنستخدمها في أي نص أو عنصر مرسوم مباشرة فوق خلفية الموقع (مش جوه كروت الورق).
class Th {
  static bool get dark => prefs.dark;
  static Color get bg => dark ? C.ink : C.cream;
  static Color get head => dark ? C.cream : C.ink; // عناوين فوق الخلفية
  static Color get fg => dark ? Colors.white : C.ink; // نص رئيسي فوق الخلفية
  static Color get fg2 => dark ? Colors.white70 : C.muted; // نص ثانوي فوق الخلفية
  static Color get accent => dark ? C.amber : C.brown; // لون تمييز للنص الصغير
  static Color get fill => dark ? Colors.white12 : const Color(0x0F000000);
  static Color get fillHover => dark ? Colors.white24 : const Color(0x1F000000);
  static Color get line => dark ? Colors.white24 : const Color(0x33000000);
  static Color get edge => dark ? Colors.white54 : Colors.black45;
  static Color get shade => dark ? Colors.black26 : const Color(0x14503A1E); // شريط الميزات
  static Color get shadow => dark ? const Color(0x99000000) : const Color(0x4D3B2714); // ظل الكروت
}

TextStyle sans(double s, {FontWeight w = FontWeight.w300, Color c = C.ink, double h = 1.5}) =>
    TextStyle(fontFamily: 'ThmanyahSans', fontSize: s, fontWeight: w, color: c, height: h);
TextStyle disp(double s, {FontWeight w = FontWeight.w700, Color c = C.ink, double h = 1.25}) =>
    TextStyle(fontFamily: 'ThmanyahSerifDisplay', fontSize: s, fontWeight: w, color: c, height: h);
TextStyle body(double s, {Color c = C.ink}) =>
    TextStyle(fontFamily: 'ThmanyahSerifText', fontSize: s, fontWeight: FontWeight.w400, color: c, height: 1.9);

bool narrow(BuildContext c) => MediaQuery.sizeOf(c).width < 860;

class Medal {
  final String title, hint;
  final IconData icon;
  final bool Function(AppState) test;
  Medal(this.title, this.hint, this.icon, this.test);
}

final medals = [
  Medal('أول خطوة', 'أنهِ أول اختبار', Icons.rocket_launch_outlined, (s) => s.results.isNotEmpty),
  Medal('متفوق', 'درجة كاملة في اختبار', Icons.emoji_events_outlined, (s) => s.results.any((r) => r.score == r.total)),
  Medal('مثابر', 'اجمع ٥٠ نقطة', Icons.local_fire_department_outlined, (s) => s.xp >= 50),
  Medal('نجم المنصة', 'اجمع ١٠٠ نقطة', Icons.star_outline, (s) => s.xp >= 100),
  Medal('محترف', 'أنهِ ٣ اختبارات', Icons.workspace_premium_outlined, (s) => s.results.length >= 3),
  Medal('أسطورة', 'اجمع ٣٠٠ نقطة', Icons.military_tech_outlined, (s) => s.xp >= 300),
  Medal('محقق مبتدئ', 'حل أول قضية إعراب', Icons.search_rounded, (s) => s.solvedCases.isNotEmpty),
  Medal('محقق محترف', 'حل ٣ قضايا إعراب', Icons.policy_outlined, (s) => s.solvedCases.length >= 3),
];

// ───────── الحركة ─────────
class Reveal extends StatefulWidget {
  final Widget child;
  final int delay;
  final Offset from;
  const Reveal({super.key, required this.child, this.delay = 0, this.from = const Offset(0, .15)});
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _go = false, _shown = false;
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
    if (o.localToGlobal(Offset.zero).dy < MediaQuery.sizeOf(context).height * .92) {
      _go = true;
      Future.delayed(Duration(milliseconds: widget.delay), () {
        if (mounted) setState(() => _shown = true);
      });
    }
  }

  @override
  void dispose() {
    _pos?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: _shown ? 1 : 0,
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOut,
        child: AnimatedSlide(
          offset: _shown ? Offset.zero : widget.from,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      );
}

class Float extends StatefulWidget {
  final Widget child;
  final double amp, phase;
  const Float({super.key, required this.child, this.amp = 10, this.phase = 0});
  @override
  State<Float> createState() => _FloatState();
}

class _FloatState extends State<Float> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        child: widget.child,
        builder: (_, ch) => Transform.translate(
          offset: Offset(0, math.sin((c.value + widget.phase) * 2 * math.pi) * widget.amp),
          child: ch,
        ),
      );
}

class Lift extends StatefulWidget {
  final Widget Function(bool hovered) builder;
  final VoidCallback? onTap;
  final double dy;
  const Lift({super.key, required this.builder, this.onTap, this.dy = -6});
  @override
  State<Lift> createState() => _LiftState();
}

class _LiftState extends State<Lift> {
  bool h = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
        onEnter: (_) => setState(() => h = true),
        onExit: (_) => setState(() => h = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(0, h ? widget.dy : 0, 0),
            child: widget.builder(h),
          ),
        ),
      );
}

class AText extends StatelessWidget {
  final String t;
  final TextStyle s;
  const AText(this.t, this.s, {super.key});
  @override
  Widget build(BuildContext context) =>
      AnimatedDefaultTextStyle(style: s, duration: const Duration(milliseconds: 250), child: Text(t));
}

class AnimBar extends StatelessWidget {
  final double v;
  final Color fg, bg;
  const AnimBar(this.v, {super.key, this.fg = C.amber, this.bg = C.line});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: v),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (_, t, __) => LinearProgressIndicator(value: t, minHeight: 10, color: fg, backgroundColor: bg),
        ),
      );
}

class RingPainter extends CustomPainter {
  final double v, w;
  final Color fg, bg;
  RingPainter(this.v, this.fg, this.bg, this.w);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(w / 2, w / 2, s.width - w, s.height - w);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..color = bg;
    c.drawArc(r, 0, 2 * math.pi, false, p);
    p.color = fg;
    c.drawArc(r, -math.pi / 2, 2 * math.pi * v, false, p);
  }

  @override
  bool shouldRepaint(RingPainter o) => o.v != v;
}

class AnimRing extends StatelessWidget {
  final double v, size;
  final Color fg, bg;
  final Widget child;
  const AnimRing({super.key, required this.v, required this.size, required this.child, this.fg = C.amber, this.bg = C.line});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: v),
        duration: const Duration(milliseconds: 1300),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: RingPainter(t, fg, bg, 12), child: Center(child: child)),
        ),
      );
}

// ───────── مكوّنات عامة ─────────
class Btn extends StatelessWidget {
  final String t;
  final VoidCallback onTap;
  final bool small, outline, onDark, ink;
  final IconData? icon;
  const Btn(this.t, this.onTap, {super.key, this.small = false, this.outline = false, this.onDark = false, this.ink = false, this.icon});
  @override
  Widget build(BuildContext context) {
    final fg = outline ? (onDark ? Colors.white : C.ink) : C.ink;
    return Lift(
      dy: -2,
      onTap: onTap,
      builder: (h) {
        final bg = ink
            ? (h ? C.ink2 : C.ink)
            : outline
                ? (h ? fg : Colors.transparent)
                : (h ? const Color(0xFFF2B85C) : C.amber);
        final tc = ink
            ? Colors.white
            : outline
                ? (h ? (onDark ? C.ink : Colors.white) : fg)
                : C.ink;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: EdgeInsets.symmetric(horizontal: small ? 20 : 32, vertical: small ? 10 : 16),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(40),
            border: outline ? Border.all(color: fg, width: 1.5) : null,
            boxShadow: [if (!outline && !ink && h) BoxShadow(color: C.amber.withAlpha(110), blurRadius: 24, offset: const Offset(0, 8))],
          ),
          child: icon == null
              ? Text(t, textAlign: TextAlign.center, style: sans(small ? 15 : 17, w: FontWeight.w700, c: tc))
              : Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(icon, color: tc, size: small ? 18 : 22),
                  const SizedBox(width: 8),
                  Text(t, style: sans(small ? 15 : 17, w: FontWeight.w700, c: tc)),
                ]),
        );
      },
    );
  }
}

class Wide extends StatelessWidget {
  final Widget child;
  final double pad;
  const Wide({super.key, required this.child, this.pad = 0});
  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Padding(padding: EdgeInsets.symmetric(horizontal: narrow(context) ? 20 : 40, vertical: pad), child: child),
        ),
      );
}

class Grid extends StatelessWidget {
  final List<Widget> items;
  final int cols;
  final double gap;
  const Grid(this.items, {super.key, this.cols = 4, this.gap = 20});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (c, bc) {
        final n = bc.maxWidth < 560 ? 1 : (bc.maxWidth < 900 ? math.min(2, cols) : cols);
        final w = (bc.maxWidth - gap * (n - 1)) / n;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final i in items) SizedBox(width: w, child: i)]);
      });
}

class Box extends StatelessWidget {
  final Widget child;
  final Color color;
  final double pad;
  const Box({super.key, required this.child, this.color = paper, this.pad = 28});
  @override
  Widget build(BuildContext context) => Paper(color: color, pad: pad, child: child);
}

InputDecoration fieldDec(String l, {IconData? icon, String? hint, bool multiline = false}) {
  OutlineInputBorder b(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    labelText: tr(l),
    hintText: hint == null ? null : tr(hint),
    hintStyle: sans(14, c: C.muted),
    labelStyle: sans(15, c: C.muted),
    alignLabelWithHint: multiline,
    prefixIcon: icon == null ? null : Icon(icon, color: C.brown),
    filled: true,
    fillColor: Colors.white,
    border: b(C.line),
    enabledBorder: b(C.line),
    focusedBorder: b(C.amber, 2),
  );
}

class TabChip extends StatelessWidget {
  final String t;
  final bool sel;
  final VoidCallback on;
  final IconData? icon;
  const TabChip(this.t, this.sel, this.on, {super.key, this.icon});
  @override
  Widget build(BuildContext context) => Lift(
        dy: -2,
        onTap: on,
        builder: (h) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
          decoration: BoxDecoration(
            color: sel ? C.amber : (h ? Th.fillHover : Th.fill),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: sel ? C.amber : Th.line),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 18, color: sel ? C.ink : Th.fg), const SizedBox(width: 7)],
            AText(t, sans(15, w: FontWeight.w700, c: sel ? C.ink : Th.fg)),
          ]),
        ),
      );
}

// صف اختيارات: سحب أفقي على الموبايل، ولفّ على سطرين على الكمبيوتر (عشان الماوس مايعرفش يسحب)
class ChipBar extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> on;
  final List<IconData>? icons;
  const ChipBar(this.labels, this.selected, this.on, {super.key, this.icons});
  @override
  Widget build(BuildContext context) {
    final chips = [for (var i = 0; i < labels.length; i++) TabChip(labels[i], i == selected, () => on(i), icon: icons?[i])];
    if (!narrow(context)) return Wrap(spacing: 10, runSpacing: 10, children: chips);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [for (final c in chips) Padding(padding: const EdgeInsetsDirectional.only(end: 10), child: c)]),
    );
  }
}

// خلفية الموقع: تدرج لوني هادي، أو لوحة التحقيق لو Config.classicBoard = true
class Backdrop extends StatelessWidget {
  final Widget child;
  const Backdrop({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Config.classicBoard
      ? CustomPaint(painter: const BoardPainter(), child: child)
      : DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: Th.dark ? const [C.ink, Color(0xFF2A1E14), Color(0xFF3B2714)] : const [Color(0xFFFBF7EE), C.cream, Color(0xFFEBDDC2)],
          ),
        ),
        child: child,
      );
}

// ───────── التنقل: شريط علوي على الكمبيوتر / تابات سفلية على الموبايل ─────────
class _Tab {
  final String label, path;
  final IconData icon, active;
  const _Tab(this.label, this.path, this.icon, this.active);
}

List<_Tab> _tabs() => [
      const _Tab('الرئيسية', '/', Icons.home_outlined, Icons.home),
      const _Tab('الدروس', '/lesson', Icons.play_circle_outline, Icons.play_circle),
      const _Tab('مهامي', '/tasks', Icons.check_circle_outline, Icons.check_circle),
      const _Tab('إنجازاتي', '/achievements', Icons.emoji_events_outlined, Icons.emoji_events),
      const _Tab('حسابي', '/profile', Icons.person_outline, Icons.person),
      if (app.isAdmin) const _Tab('المستر', '/admin', Icons.admin_panel_settings_outlined, Icons.admin_panel_settings),
      const _Tab('الإعدادات', '/settings', Icons.settings_outlined, Icons.settings),
    ];

// شريط الكمبيوتر
class Nav extends StatelessWidget {
  final bool dark;
  const Nav({super.key, this.dark = false});
  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : C.ink;
    final items = <String, String>{
      'الرئيسية': '/',
      'الدروس': '/lesson',
      'مهامي': '/tasks',
      'إنجازاتي': '/achievements',
      if (app.isAdmin) 'لوحة المستر': '/admin',
      'الإعدادات': '/settings',
    };
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Wide(
      child: SizedBox(
        height: 92,
        child: Row(children: [
          Lift(
            dy: -2,
            onTap: () => context.go('/'),
            builder: (_) => Image.asset(dark ? 'assets/images/logo_light.png' : 'assets/images/logo_dark.png', height: 52),
          ),
          const Spacer(),
          for (final e in items.entries)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: MediaQuery.sizeOf(context).width < 1150 ? 8 : 16),
              child: Lift(
                dy: -2,
                onTap: () => context.go(e.value),
                builder: (h) => AText(e.key, sans(16, w: FontWeight.w700, c: h ? Th.accent : fg)),
              ),
            ),
          const SizedBox(width: 8),
          app.loggedIn
              ? Btn(app.isAdmin ? app.name!.split(' ').first : app.name!, () => context.go('/profile'), small: true)
              : Btn('ابدأ مجانًا', () => context.go('/auth'), small: true),
        ]),
      ),
    ));
  }
}

class Footer extends StatelessWidget {
  const Footer({super.key});
  @override
  Widget build(BuildContext context) => Container(
        color: C.ink,
        child: Wide(
          pad: 48,
          child: Column(children: [
            Row(children: [
              Image.asset('assets/images/logo_light.png', height: 56),
              const Spacer(),
              Text('منصة تعليمية مجانية', style: sans(16, w: FontWeight.w700, c: C.amber)),
            ]),
            const SizedBox(height: 24),
            const Divider(color: Colors.white24),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text('© ٢٠٢٦ أ/ محمد النقيب — جميع الحقوق محفوظة', style: sans(15, c: Colors.white70)),
            ),
          ]),
        ),
      );
}

// إطار كل الصفحات: بيختار لوحده تصميم الكمبيوتر أو الموبايل
class Frame extends StatelessWidget {
  final String path;
  final Widget child;
  final bool bare; // true = الصفحة بتتحكم في عرضها وهوامشها بنفسها (زي الرئيسية)
  const Frame({super.key, required this.path, required this.child, this.bare = false});

  Widget _body(BuildContext context) => bare ? child : Wide(pad: 12, child: child);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => narrow(context) ? _mobile(context) : _desktop(context),
      );

  Widget _desktop(BuildContext context) => Scaffold(
        backgroundColor: Th.bg,
        body: SingleChildScrollView(
          child: Backdrop(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Nav(dark: Th.dark),
              _body(context),
              const SizedBox(height: 72),
              const Footer(),
            ]),
          ),
        ),
      );

  Widget _mobile(BuildContext context) => Scaffold(
        backgroundColor: Th.bg,
        appBar: AppBar(
          backgroundColor: Th.bg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 64,
          automaticallyImplyLeading: false,
          titleSpacing: 20,
          title: GestureDetector(
            onTap: () => context.go('/'),
            child: Image.asset(Th.dark ? 'assets/images/logo_light.png' : 'assets/images/logo_dark.png', height: 38, alignment: AlignmentDirectional.centerStart),
          ),
          actions: [
            if (!app.loggedIn)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 16),
                child: Center(child: Btn('دخول', () => context.go('/auth'), small: true)),
              ),
          ],
        ),
        body: SingleChildScrollView(
          child: Backdrop(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _body(context),
              const SizedBox(height: 40),
              const Footer(),
            ]),
          ),
        ),
        bottomNavigationBar: BottomTabs(path: path),
      );
}

class BottomTabs extends StatelessWidget {
  final String path;
  const BottomTabs({super.key, required this.path});
  bool _on(String p) => p == '/' ? path == '/' : path.startsWith(p);
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Th.dark ? const Color(0xFF1B140F) : const Color(0xFFFFFBF2), border: Border(top: BorderSide(color: Th.dark ? Colors.white12 : C.line))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(children: [
              for (final t in _tabs())
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.go(t.path),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        width: 58,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: _on(t.path) ? C.amber : Colors.transparent, borderRadius: BorderRadius.circular(20)),
                        child: Icon(_on(t.path) ? t.active : t.icon, size: 22, color: _on(t.path) ? C.ink : (Th.dark ? Colors.white70 : C.muted)),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(fit: BoxFit.scaleDown, child: AText(t.label, sans(12, w: FontWeight.w700, c: _on(t.path) ? Th.accent : (Th.dark ? Colors.white70 : C.muted)))),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );
}
