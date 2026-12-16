// صفحة الإعدادات: المظهر (داكن/فاتح) + اللغة + حجم الخط + الحساب (وتسجيل الخروج).
// على الكمبيوتر بتتفتح من "الإعدادات" في الشريط العلوي، وعلى الموبايل من تاب "الإعدادات" تحت.
import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'avatar.dart';
import 'core.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Frame(
        path: '/settings',
        child: ListenableBuilder(
          listenable: Listenable.merge([app, prefs]),
          builder: (context, _) {
            final n = narrow(context);
            final cards = <Widget>[
              _appearance(),
              _language(),
              _fontSize(),
              _account(context),
            ];
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Reveal(
                child: Row(children: [
                  Text('الإعدادات', style: disp(n ? 34 : 46, w: FontWeight.w900, c: Th.head)),
                  const SizedBox(width: 14),
                  Float(amp: 6, child: const Icon(Icons.settings_rounded, color: C.amber, size: 40)),
                ]),
              ),
              const SizedBox(height: 20),
              Grid(cols: 2, [for (var i = 0; i < cards.length; i++) Reveal(delay: i * 90, child: cards[i])]),
              const SizedBox(height: 24),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Btn('استعادة الإعدادات الافتراضية', prefs.reset, small: true, outline: true, onDark: Th.dark),
              ),
              const SizedBox(height: 28),
              Reveal(child: _about()),
            ]);
          },
        ),
      );

  // ───── المظهر ─────
  Widget _appearance() => Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const _Head(Icons.palette_outlined, 'المظهر'),
          const SizedBox(height: 8),
          Text('اختار الشكل اللي يريّحك في القراءة.', style: sans(15, c: C.muted, h: 1.7)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: _Choice(Icons.dark_mode_rounded, 'داكن', prefs.dark, () => prefs.setDark(true))),
            const SizedBox(width: 12),
            Expanded(child: _Choice(Icons.light_mode_rounded, 'فاتح', !prefs.dark, () => prefs.setDark(false))),
          ]),
        ]),
      );

  // ───── اللغة ─────
  Widget _language() => Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const _Head(Icons.language_rounded, 'اللغة'),
          const SizedBox(height: 8),
          Text('اختار لغة الواجهة. محتوى الدروس يفضل زي ما كتبه المستر.', style: sans(15, c: C.muted, h: 1.7)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: _Choice(Icons.translate_rounded, 'العربية', !prefs.isEn, () => prefs.setLang('ar'))),
            const SizedBox(width: 12),
            Expanded(child: _Choice(Icons.translate_rounded, 'English', prefs.isEn, () => prefs.setLang('en'))),
          ]),
        ]),
      );

  // ───── حجم الخط ─────
  Widget _fontSize() {
    final pct = (prefs.fontScale * 100).round();
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _Head(Icons.text_fields_rounded, 'حجم الخط'),
        const SizedBox(height: 8),
        Text('كبّر الخط أو صغّره بالشكل اللي يريحك.', style: sans(15, c: C.muted, h: 1.7)),
        const SizedBox(height: 10),
        Row(children: [
          Text(prefs.isEn ? 'A' : 'أ', style: sans(14, w: FontWeight.w700, c: C.muted)),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 6,
                activeTrackColor: C.amber,
                inactiveTrackColor: C.line,
                thumbColor: C.brown,
                overlayColor: C.amber.withAlpha(40),
                activeTickMarkColor: C.brown.withAlpha(90),
                inactiveTickMarkColor: C.muted.withAlpha(70),
              ),
              child: Slider(
                value: prefs.fontStep.toDouble(),
                min: 0,
                max: (fontSteps.length - 1).toDouble(),
                divisions: fontSteps.length - 1,
                onChanged: (v) => prefs.setFont(v.round()),
              ),
            ),
          ),
          Text(prefs.isEn ? 'A' : 'أ', style: sans(26, w: FontWeight.w700, c: C.muted)),
        ]),
        Center(child: Text('${arNum(pct)}٪', style: sans(16, w: FontWeight.w700, c: C.brown))),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
          child: Text('ده مثال على حجم الخط اللي اخترته.', style: sans(16, h: 1.7)),
        ),
      ]),
    );
  }

  // ───── الحساب ─────
  Widget _account(BuildContext context) {
    const head = _Head(Icons.person_outline_rounded, 'الحساب');
    if (!app.loggedIn) {
      return Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          head,
          const SizedBox(height: 12),
          Text('أنت غير مسجّل الدخول. سجّل حسابك علشان نحفظ تقدّمك وإنجازاتك.', style: sans(15, c: C.muted, h: 1.7)),
          const SizedBox(height: 18),
          Align(alignment: AlignmentDirectional.centerStart, child: Btn('تسجيل الدخول', () => context.go('/auth'), small: true)),
        ]),
      );
    }
    final email = app.email ?? '';
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        head,
        const SizedBox(height: 16),
        Row(children: [
          const UserAvatar(size: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.name ?? '', style: disp(22)),
              if (email.isNotEmpty) Directionality(textDirection: TextDirection.ltr, child: Text(email, style: sans(14, c: C.muted))),
              Text(app.grade, style: sans(14, c: C.muted)),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        Wrap(spacing: 10, runSpacing: 10, children: [
          Btn('غيّر صورتك', () => showAvatarDialog(context), small: true, outline: true),
          Btn('تسجيل الخروج', () => _logout(context), small: true, ink: true),
        ]),
      ]),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: C.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('تسجيل الخروج', style: disp(24)),
        content: Text('هل تريد تسجيل الخروج من حسابك؟', style: sans(16, h: 1.7)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('إلغاء', style: sans(15, w: FontWeight.w700, c: C.muted))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text('خروج', style: sans(15, w: FontWeight.w700, c: C.red))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final router = GoRouter.of(context);
    await app.signOut();
    router.go('/');
  }

  // ───── عن المنصة ─────
  static const _why = [
    (Icons.volunteer_activism_rounded, 'مجانية بالكامل', 'الدروس والاختبارات والألعاب من غير اشتراك ولا مصاريف.'),
    (Icons.fact_check_rounded, 'مذاكرة مش مجرد فرجة', 'اختبار بعد كل درس يعرّفك مستواك، وألعاب مطابقة وترتيب جمل تثبّت القاعدة.'),
    (Icons.workspace_premium_rounded, 'تقدّمك قدّام عينك', 'نقاط ومستويات وشارات، وكلها محفوظة على حسابك.'),
    (Icons.devices_rounded, 'معاك على أي جهاز', 'موقع وتطبيق أندرويد وتطبيق كمبيوتر بحساب واحد.'),
  ];

  Widget _about() => Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const _Head(Icons.info_outline_rounded, 'عن المنصة'),
          const SizedBox(height: 18),
          Text('العربي مش صعب لمّا يتشرح صح وبالترتيب', style: disp(28)),
          const SizedBox(height: 10),
          Text(
            'منصة النقيب بتجمع العربي للإعدادي والثانوي مع أ/ محمد النقيب في مكان واحد. بدل ما تتوه بين فيديوهات متفرقة وملازم كتير، كل صف ليه «ملف» خاص بيه، مترتب وحدة بوحدة: تشوف الدرس، تختبر نفسك فيه، وتثبّته باللعب.',
            style: sans(16, c: C.muted, h: 1.9),
          ),
          const SizedBox(height: 24),
          Grid(cols: 2, [
            for (final f in _why)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(f.$1, color: C.brown, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(f.$2, style: disp(19)),
                    const SizedBox(height: 4),
                    Text(f.$3, style: sans(15, c: C.muted, h: 1.7)),
                  ]),
                ),
              ]),
          ]),
          const SizedBox(height: 22),
          Divider(color: C.brown.withAlpha(50)),
          const SizedBox(height: 8),
          Text('© ٢٠٢٦ أ/ محمد النقيب — جميع الحقوق محفوظة', style: sans(14, c: C.muted)),
        ]),
      );
}

class _Head extends StatelessWidget {
  final IconData icon;
  final String t;
  const _Head(this.icon, this.t);
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: C.ink, shape: BoxShape.circle),
          child: Icon(icon, color: C.amber, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(t, style: disp(24))),
      ]);
}

// اختيار (داكن/فاتح - عربي/English): نفس شكل اختيارات الاختبار
class _Choice extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback tap;
  const _Choice(this.icon, this.label, this.on, this.tap);
  @override
  Widget build(BuildContext context) => Lift(
        dy: -2,
        onTap: tap,
        builder: (h) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
          decoration: BoxDecoration(
            color: on ? C.ink : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: (on || h) ? C.amber : C.line, width: on ? 2.2 : 1.6),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 30, color: on ? C.amber : C.brown),
            const SizedBox(height: 8),
            AText(label, sans(16, w: FontWeight.w700, c: on ? Colors.white : C.ink)),
          ]),
        ),
      );
}
