import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'avatar.dart';
import 'core.dart';
import 'download.dart';
import 'scene.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => const Frame(
        path: '/',
        bare: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Hero(),
          _Case(),
          _Grades(),
          _Features(),
          DownloadSection(),
          _Cta(),
        ]),
      );
}

class _Pill extends StatelessWidget {
  final String t;
  final IconData i;
  const _Pill(this.t, this.i);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(60), blurRadius: 24, offset: const Offset(0, 10))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, color: C.brown, size: 20),
          const SizedBox(width: 8),
          Text(t, style: sans(14, w: FontWeight.w700)),
        ]),
      );
}

class _Hero extends StatefulWidget {
  const _Hero();
  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  bool lit = true;
  Offset mouse = Offset.zero;
  @override
  Widget build(BuildContext context) {
    final n = narrow(context);
    // على الموبايل الورق صغير وهادي وورا الكلام، عشان مايغطيش العنوان
    final papers = Positioned.fill(child: FlyingPapers(drift: mouse, scale: n ? .38 : .65, opacity: n ? .4 : .5));
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Reveal(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(border: Border.all(color: Th.accent), borderRadius: BorderRadius.circular(30)),
          child: Text('مجاني بالكامل • للإعدادي والثانوية العامة', style: sans(14, w: FontWeight.w700, c: Th.accent)),
        ),
      ),
      const SizedBox(height: 22),
      Reveal(
        delay: 120,
        child: Text.rich(TextSpan(
          style: disp(n ? 40 : 64, w: FontWeight.w900, c: Th.fg, h: 1.4),
          children: const [
            TextSpan(text: 'اتعلّم العربي صح،\n'),
            TextSpan(text: 'خطوة بخطوة', style: TextStyle(color: C.amber)),
          ],
        )),
      ),
      const SizedBox(height: 20),
      Reveal(
        delay: 260,
        child: Text('دروس بالفيديو مرتبة، اختبار بعد كل درس، ألعاب تعليمية وامتحانات شاملة مع أ/ محمد النقيب.',
            style: sans(n ? 17 : 19, c: Th.fg2, h: 1.8)),
      ),
      const SizedBox(height: 30),
      Reveal(
        delay: 400,
        child: Wrap(spacing: 14, runSpacing: 14, children: [
          Btn('ابدأ رحلتك مجانًا', () => context.go('/auth')),
          Btn('شاهد الدروس', () => context.go('/lesson'), outline: true, onDark: Th.dark),
        ]),
      ),
      const SizedBox(height: 28),
      Reveal(
        delay: 520,
        child: Wrap(spacing: 22, runSpacing: 10, children: [
          for (final t in ['دروس مرتبة', 'اختبار لكل درس', 'تقدّمك محفوظ'])
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.check_circle, color: C.amber, size: 20),
              const SizedBox(width: 8),
              Text(t, style: sans(15, w: FontWeight.w700, c: Th.fg)),
            ]),
        ]),
      ),
    ]);

    final photo = Stack(clipBehavior: Clip.none, children: [
      Tilt(
        max: .12,
        child: Paper(
          pad: 10,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: AspectRatio(
              aspectRatio: 1456 / 815,
              child: Stack(fit: StackFit.expand, children: [
                Image.asset('assets/images/teacher.jpg', fit: BoxFit.cover),
                IgnorePointer(child: AnimatedContainer(duration: const Duration(milliseconds: 500), color: Colors.black.withAlpha(lit ? 0 : 190))),
                // زر فوق اللمبة اللي في الصورة
                Align(
                  alignment: const Alignment(-.6, -.26),
                  child: Tooltip(
                    message: tr(lit ? 'اطفي النور' : 'نوّر المكتب'),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => setState(() => lit = !lit),
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [C.amber.withAlpha(lit ? 60 : 230), C.amber.withAlpha(0)]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
      Positioned(top: -18, left: -10, child: Float(phase: .3, amp: 6, child: const _Pill('اختبار بعد كل درس', Icons.quiz_outlined))),
      const Positioned(bottom: -34, right: -8, child: Float(phase: .6, amp: 6, child: Cube())),
    ]);

    return MouseRegion(
      onHover: (e) {
        final size = MediaQuery.sizeOf(context);
        setState(() => mouse = Offset(e.localPosition.dx / size.width - .5, e.localPosition.dy / size.height - .5));
      },
      child: Stack(children: [
      Positioned.fill(
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: lit ? 1 : 0,
            duration: const Duration(milliseconds: 500),
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: RadialGradient(center: const Alignment(-.5, 0), radius: .5, colors: [C.amber.withAlpha(70), C.amber.withAlpha(0)])),
            ),
          ),
        ),
      ),
      if (n) papers,
      Column(children: [
        Wide(
          pad: n ? 24 : 36,
          child: n
              ? Column(children: [text, const SizedBox(height: 40), photo])
              : Row(children: [
                  Expanded(flex: 5, child: text),
                  const SizedBox(width: 48),
                  Expanded(flex: 6, child: photo),
                ]),
        ),
        const SizedBox(height: 40),
      ]),
      if (!n) papers,
    ]),
    );
  }
}

// «قضية إعراب»: الزائر يجرّب المنصة من أول صفحة
class _Case extends StatefulWidget {
  const _Case();
  @override
  State<_Case> createState() => _CaseState();
}

class _CaseState extends State<_Case> {
  // قبل الكلمة، الكلمة المتهمة، بعدها، الإعراب، الدليل
  static const cases = [
    ('قرأ', 'الطالبُ', 'الدرسَ', 'فاعل', 'هو اللي عمل القراءة، والضمة كشفته.'),
    ('فهم الطالبُ', 'القاعدةَ', '', 'مفعول به', 'الفهم وقع عليها، وعلامتها الفتحة.'),
    ('', 'العلمُ', 'نورٌ', 'مبتدأ', 'بدأنا بيه الجملة، ومحتاج خبر يكمّل معناه.'),
    ('الصبرُ', 'مفتاحُ', 'الفرجِ', 'خبر', 'كمّل معنى المبتدأ «الصبرُ»، وعلامته الضمة.'),
    ('يحترم المعلمَ', 'طلابُه', '', 'فاعل', 'اتأخر عن المفعول، بس الضمة فضحته: هو اللي بيعمل الاحترام.'),
  ];
  int i = 0;
  String? pick;

  Widget _option(String o) {
    final answer = cases[i].$4;
    final chosen = pick == o;
    final ok = chosen && o == answer;
    return Lift(
      dy: -3,
      onTap: pick == answer ? null : () => setState(() => pick = o),
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
        decoration: BoxDecoration(
          color: ok ? const Color(0xFFE4F3E9) : (chosen ? const Color(0xFFFBE6E2) : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ok ? C.green : (chosen ? C.red : (h ? C.amber : C.line)), width: 1.8),
        ),
        child: Text(o, style: sans(17, w: FontWeight.w700)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = narrow(context);
    final c = cases[i];
    final solved = pick == c.$4;
    final last = i == cases.length - 1;
    return Wide(
      pad: n ? 32 : 56,
      child: Reveal(
        child: Paper(
          pad: n ? 22 : 40,
          child: Column(children: [
            Text('قضية إعراب', style: disp(n ? 28 : 36, h: 1.5)),
            const SizedBox(height: 8),
            Text('الكلمة الحمرا هي المتهمة. اقرا الدليل واكشف إعرابها.', textAlign: TextAlign.center, style: sans(16, c: C.muted, h: 1.7)),
            const SizedBox(height: 6),
            Text(prefs.isEn ? 'Case ${i + 1} of ${cases.length}' : 'القضية ${arNum(i + 1)} من ${arNum(cases.length)}', style: sans(14, w: FontWeight.w700, c: C.brown)),
            const SizedBox(height: 18),
            Text.rich(
              TextSpan(style: disp(n ? 32 : 52, h: 1.8), children: [
                TextSpan(text: '${c.$1} '),
                TextSpan(text: c.$2, style: TextStyle(color: solved ? C.green : thread, fontWeight: FontWeight.w900)),
                TextSpan(text: ' ${c.$3}'),
              ]),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 18),
            Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
              for (final o in const ['فاعل', 'مفعول به', 'مبتدأ', 'خبر']) _option(o),
            ]),
            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              child: Padding(
                padding: const EdgeInsets.only(top: 20),
                child: solved
                    ? Column(children: [
                        const Stamp('تم حل القضية', color: C.green),
                        const SizedBox(height: 14),
                        Text(c.$5, textAlign: TextAlign.center, style: sans(17, w: FontWeight.w700, h: 1.7)),
                        const SizedBox(height: 18),
                        Btn(
                          last ? 'افتح ملف صفّك' : 'القضية الجاية',
                          last
                              ? () => context.go(app.loggedIn ? '/lesson' : '/auth')
                              : () => setState(() {
                                    i++;
                                    pick = null;
                                  }),
                        ),
                      ])
                    : (pick == null
                        ? const SizedBox(width: double.infinity)
                        : Text('مش هو ده. بص على الحركة اللي في آخر الكلمة وجرّب تاني.', textAlign: TextAlign.center, style: sans(15, w: FontWeight.w700, c: C.red))),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Grades extends StatelessWidget {
  const _Grades();
  @override
  Widget build(BuildContext context) => Wide(
        pad: 80,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Reveal(child: Text('اختر صفّك وابدأ', style: disp(38, c: Th.head))),
          const SizedBox(height: 8),
          Reveal(delay: 80, child: Text('كل صف له دروسه واختباراته وألعابه الخاصة.', style: sans(18, c: Th.fg2))),
          const SizedBox(height: 36),
          Grid([for (var i = 0; i < grades.length; i++) Reveal(delay: i * 110, child: _GradeCard(i))]),
        ]),
      );
}

class _GradeCard extends StatelessWidget {
  final int i;
  const _GradeCard(this.i);

  // أيقونة معبّرة لكل ملف (حسب ترتيب الصفوف في grades)
  static const _icons = [
    Icons.auto_stories_rounded, // الأول الإعدادي: بداية الرحلة
    Icons.spellcheck_rounded, // الثاني الإعدادي: تثبيت القواعد
    Icons.school_rounded, // الثالث الإعدادي: ختام المرحلة
    Icons.rocket_launch_rounded, // الأول الثانوي: انطلاقة
    Icons.psychology_rounded, // الثاني الثانوي: فهم وتعمّق
    Icons.emoji_events_rounded, // الثالث الثانوي: مرحلة الحسم
    Icons.history_edu_rounded, // الثانوية العامة (نظام قديم)
  ];

  String _arIndex(int index) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    final numStr = (index + 1).toString().padLeft(2, '0');
    return numStr.split('').map((ch) {
      final d = int.tryParse(ch);
      return d != null ? digits[d] : ch;
    }).join();
  }

  @override
  Widget build(BuildContext context) => Tilt(
        max: .2,
        child: Lift(
          onTap: () => context.go('/lesson?g=$i'),
          builder: (h) => Paper(
            color: h ? sticky : paper,
            angle: h ? 0 : (i.isEven ? -.025 : .025),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('ملف ${_arIndex(i)}', style: disp(34, w: FontWeight.w900, c: thread)),
                const Spacer(),
                AnimatedScale(
                  scale: h ? 1.12 : 1,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutBack,
                  child: AnimatedRotation(
                    turns: h ? -.03 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: C.ink,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withAlpha(h ? 90 : 50), blurRadius: h ? 18 : 10, offset: const Offset(0, 6))],
                      ),
                      child: Icon(_icons[i % _icons.length], color: C.amber, size: 30),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 18),
              Text(grades[i], style: disp(24)),
              const SizedBox(height: 6),
              Text('دروس • اختبارات • ألعاب', style: sans(15, c: C.muted)),
              const SizedBox(height: 18),
              Row(children: [
                Icon(h ? Icons.folder_open_rounded : Icons.folder_rounded, size: 26, color: C.brown),
                const SizedBox(width: 8),
                Text('افتح الملف', style: sans(15, w: FontWeight.w700, c: C.brown)),
                const Spacer(),
                AnimatedSlide(
                  offset: h ? const Offset(-.25, 0) : Offset.zero,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  child: const Icon(Icons.arrow_forward_rounded, size: 22, color: C.brown),
                ),
              ]),
            ]),
          ),
        ),
      );
}

class _Features extends StatelessWidget {
  const _Features();
  static const items = [
    (Icons.play_circle_outline, 'دروس منظمة', 'فيديوهات مرتبة وحدة بوحدة، تشاهدها في أي وقت.'),
    (Icons.quiz_outlined, 'اختبار بعد كل درس', 'اعرف مستواك فورًا وراجع نقاط ضعفك.'),
    (Icons.sports_esports_outlined, 'ألعاب تعليمية', 'ذاكر وانت بتلعب، وراجع القاعدة بطريقة ممتعة.'),
    (Icons.workspace_premium_outlined, 'امتحانات شاملة', 'استعد للامتحان الحقيقي واجمع الشارات.'),
  ];
  @override
  Widget build(BuildContext context) => Container(
        color: Th.shade,
        child: Wide(
          pad: 80,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Reveal(child: Text('كل اللي تحتاجه في مكان واحد', style: disp(38, c: Th.head))),
            const SizedBox(height: 36),
            Grid([for (var i = 0; i < items.length; i++) Reveal(delay: i * 110, child: _FeatureCard(items[i]))]),
          ]),
        ),
      );
}

class _FeatureCard extends StatelessWidget {
  final (IconData, String, String) f;
  const _FeatureCard(this.f);
  @override
  Widget build(BuildContext context) => Tilt(
        max: .2,
        child: Paper(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(color: C.ink, shape: BoxShape.circle),
              child: Icon(f.$1, color: C.amber, size: 28),
            ),
            const SizedBox(height: 18),
            Text(f.$2, style: disp(22)),
            const SizedBox(height: 8),
            Text(f.$3, style: sans(16, c: C.muted, h: 1.7)),
          ]),
        ),
      );
}

class _Cta extends StatelessWidget {
  const _Cta();
  @override
  Widget build(BuildContext context) => Wide(
        pad: 80,
        child: Reveal(
          child: Container(
            padding: EdgeInsets.all(narrow(context) ? 28 : 56),
            decoration: BoxDecoration(color: C.amber, borderRadius: BorderRadius.circular(40)),
            child: Column(children: [
              Text('جاهز تبدأ؟', style: disp(42, w: FontWeight.w900)),
              const SizedBox(height: 10),
              Text('أنشئ حسابك المجاني الآن وابدأ أول درس خلال دقيقة.', textAlign: TextAlign.center, style: sans(19, w: FontWeight.w700)),
              const SizedBox(height: 26),
              Btn('أنشئ حسابك', () => context.go('/auth'), ink: true),
            ]),
          ),
        ),
      );
}
