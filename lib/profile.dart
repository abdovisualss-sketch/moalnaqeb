import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'avatar.dart';
import 'core.dart';
import 'scene.dart';

Widget _cardHead(IconData ic, String t) => Row(children: [
      Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(color: C.ink, shape: BoxShape.circle),
        child: Icon(ic, color: C.amber, size: 22),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(t, style: disp(24))),
    ]);

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  // كارتين جنب بعض بنفس الارتفاع على الكمبيوتر، وتحت بعض على الموبايل
  Widget _pair(bool n, Widget a, Widget b) => n
      ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(height: 20), b])
      : IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: a),
            const SizedBox(width: 20),
            Expanded(child: b),
          ]),
        );

  @override
  Widget build(BuildContext context) => Frame(
        path: '/profile',
        child: ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final n = narrow(context);
            final scores = [for (final r in app.results) r.total == 0 ? 0 : r.score * 100 ~/ r.total];
            final int? avg = scores.isEmpty ? null : scores.reduce((a, b) => a + b) ~/ scores.length;

            // الصورة الشخصية (بالضغط عليها بتتغيّر)
            final avatar = Tooltip(
              message: tr('غيّر صورتك'),
              child: Lift(
                dy: -3,
                onTap: () => showAvatarDialog(context),
                builder: (h) => Stack(clipBehavior: Clip.none, children: [
                  UserAvatar(size: n ? 96 : 116),
                  PositionedDirectional(
                    end: -2,
                    bottom: 2,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: h ? Colors.white : C.amber,
                        shape: BoxShape.circle,
                        border: Border.all(color: C.ink, width: 3),
                      ),
                      child: const Icon(Icons.photo_camera_rounded, size: 17, color: C.ink),
                    ),
                  ),
                ]),
              ),
            );

            final xpInLevel = app.xp % 100;
            final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.name ?? '', style: disp(n ? 28 : 34, c: Colors.white)),
              const SizedBox(height: 8),
              Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                _Pill(Icons.school_rounded, app.grade),
                _Pill(Icons.military_tech_rounded, 'المستوى ${arNum(app.level)}', amber: true),
              ]),
              const SizedBox(height: 10),
              LevelProgress(value: app.progress, level: app.level),
              Row(children: [
                Text('${arNum(xpInLevel)} من ١٠٠ نقطة', style: sans(14, w: FontWeight.w700, c: Colors.white70)),
                const Spacer(),
                Text('باقي ${arNum(100 - xpInLevel)} للمستوى ${arNum(app.level + 1)}', style: sans(14, c: Colors.white70)),
              ]),
            ]);

            final buttons = <Widget>[
              if (app.isAdmin) Btn('لوحة المستر', () => context.go('/admin'), small: true),
              Btn('غيّر صورتك', () => showAvatarDialog(context), small: true, outline: true, onDark: true),
              Btn('تسجيل الخروج', () async {
                final router = GoRouter.of(context);
                await app.signOut();
                router.go('/');
              }, outline: true, onDark: true, small: true),
            ];
            final out = n
                ? Wrap(spacing: 10, runSpacing: 10, children: buttons)
                : SizedBox(
                    width: 190,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (var i = 0; i < buttons.length; i++) ...[if (i > 0) const SizedBox(height: 10), buttons[i]],
                    ]),
                  );

            Lesson? next;
            for (final l in content.flat(app.grade)) {
              if (!app.isDone(l.id)) {
                next = l;
                break;
              }
            }
            final nx = next;
            final gi = grades.indexOf(app.grade) < 0 ? 0 : grades.indexOf(app.grade);

            final head = Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [C.ink, Color(0xFF3B2714)]),
                borderRadius: BorderRadius.circular(36),
                border: Border.all(color: Colors.white10),
              ),
              child: Stack(children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(center: const Alignment(.95, -.9), radius: 1.1, colors: [C.amber.withAlpha(46), C.amber.withAlpha(0)]),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(n ? 22 : 34),
                  child: n
                      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [avatar, const SizedBox(height: 18), info, const SizedBox(height: 18), out])
                      : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                          avatar,
                          const SizedBox(width: 30),
                          Expanded(child: info),
                          const SizedBox(width: 24),
                          out,
                        ]),
                ),
              ]),
            );

            final stats = <(String, IconData, int?, String)>[
              ('نقاط الخبرة', Icons.bolt_rounded, app.xp, ''),
              ('دروس مكتملة', Icons.menu_book_rounded, app.doneCount, ''),
              ('اختبارات منجزة', Icons.fact_check_rounded, app.results.length, ''),
              ('متوسط الدرجات', Icons.insights_rounded, avg, '٪'),
            ];

            final cont = Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _cardHead(Icons.play_circle_fill_rounded, 'كمّل من حيث وقفت'),
                const SizedBox(height: 14),
                Text(
                  nx == null
                      ? (content.flat(app.grade).isEmpty ? 'لسه مفيش دروس لصفك.' : 'أنهيت كل الدروس المتاحة، أحسنت!')
                      : '${nx.title} — ${content.unitById(nx.unitId)?.title ?? ''}',
                  style: sans(17, c: C.muted),
                ),
                const SizedBox(height: 20),
                Btn('كمّل الدرس', () => context.go(nx == null ? '/lesson?g=$gi' : '/lesson?g=$gi&l=${nx.id}')),
              ]),
            );

            final recent = Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _cardHead(Icons.fact_check_rounded, 'آخر النتائج'),
                const SizedBox(height: 12),
                if (app.results.isEmpty)
                  Row(children: [
                    Container(width: 52, height: 52, decoration: const BoxDecoration(color: C.ink, shape: BoxShape.circle), child: const Icon(Icons.quiz_outlined, color: C.amber, size: 26)),
                    const SizedBox(width: 14),
                    Expanded(child: Text('لم تحل أي اختبار بعد — ابدأ بأول درس!', style: sans(16, c: C.muted))),
                  ]),
                for (final r in app.results.reversed.take(4))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(children: [
                      Expanded(child: Text(r.title, style: sans(16, w: FontWeight.w700))),
                      _ScoreChip(r),
                    ]),
                  ),
              ]),
            );

            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Reveal(child: head),
              const SizedBox(height: 20),
              Grid([
                for (var i = 0; i < stats.length; i++)
                  Reveal(delay: 100 + i * 80, child: _Stat(stats[i].$1, stats[i].$2, stats[i].$3, suffix: stats[i].$4)),
              ]),
              const SizedBox(height: 20),
              _pair(n, Reveal(delay: 150, child: cont), Reveal(delay: 250, child: recent)),
            ]);
          },
        ),
      );
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool amber;
  const _Pill(this.icon, this.text, {this.amber = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: amber ? C.amber : Colors.white12,
          borderRadius: BorderRadius.circular(20),
          border: amber ? null : Border.all(color: Colors.white24),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 17, color: amber ? C.ink : Colors.white70),
          const SizedBox(width: 6),
          Text(text, style: sans(14, w: FontWeight.w700, c: amber ? C.ink : Colors.white)),
        ]),
      );
}

class _ScoreChip extends StatelessWidget {
  final Result r;
  const _ScoreChip(this.r);
  @override
  Widget build(BuildContext context) {
    final ratio = r.total == 0 ? 0.0 : r.score / r.total;
    final col = ratio >= 1 ? C.green : (ratio >= .5 ? C.brown : C.red);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: col.withAlpha(34), borderRadius: BorderRadius.circular(20)),
      child: Text('${arNum(r.score)} من ${arNum(r.total)}', style: sans(15, w: FontWeight.w900, c: col)),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, suffix;
  final IconData icon;
  final int? value;
  const _Stat(this.label, this.icon, this.value, {this.suffix = ''});
  @override
  Widget build(BuildContext context) {
    final big = disp(40, w: FontWeight.w900, c: C.brown);
    return Lift(
      dy: -4,
      builder: (h) => Box(
        pad: 22,
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              value == null
                  ? Text('—', style: big)
                  : TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: value!.toDouble()),
                      duration: const Duration(milliseconds: 1100),
                      curve: Curves.easeOutCubic,
                      builder: (_, t, __) => Text('${arNum(t.round())}$suffix', style: big),
                    ),
              Text(label, style: sans(16, c: C.muted)),
            ]),
          ),
          AnimatedScale(
            scale: h ? 1.12 : 1,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutBack,
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(color: C.ink, shape: BoxShape.circle),
              child: Icon(icon, color: C.amber, size: 24),
            ),
          ),
        ]),
      ),
    );
  }
}

class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});

  static const _accents = [
    Color(0xFF4F7CAC),
    Color(0xFFE8A33D),
    Color(0xFFE2703A),
    Color(0xFFEFB920),
    Color(0xFF3F8F5B),
    Color(0xFF9C4F96),
  ];

  @override
  Widget build(BuildContext context) => Frame(
        path: '/achievements',
        child: ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final got = medals.where((m) => m.test(app)).length;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Reveal(
                child: Row(children: [
                  Text('إنجازاتي', style: disp(46, w: FontWeight.w900, c: Th.head)),
                  const SizedBox(width: 14),
                  Float(amp: 6, child: const Icon(Icons.emoji_events_rounded, color: C.amber, size: 40)),
                ]),
              ),
              const SizedBox(height: 20),
              Grid(cols: 2, [
                Reveal(
                  delay: 100,
                  child: Box(
                    child: Row(children: [
                      AnimRing(
                        v: app.progress,
                        size: 130,
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text('المستوى', style: sans(14, c: C.muted)),
                          Text(arNum(app.level), style: disp(36, w: FontWeight.w900)),
                        ]),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${arNum(100 - app.xp % 100)} نقطة للمستوى التالي', style: disp(22)),
                          const SizedBox(height: 6),
                          Text('كل إجابة صحيحة = ١٠ نقاط', style: sans(16, c: C.muted)),
                        ]),
                      ),
                    ]),
                  ),
                ),
                Reveal(
                  delay: 200,
                  child: Box(
                    color: C.ink,
                    child: SizedBox(
                      height: 130,
                      child: Row(children: [
                        Expanded(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text.rich(TextSpan(children: [
                              TextSpan(text: arNum(got), style: disp(54, w: FontWeight.w900, c: C.amber)),
                              TextSpan(text: ' من ${arNum(medals.length)}', style: disp(24, c: Colors.white54)),
                            ])),
                            Text('شارات مكتسبة', style: sans(18, c: Colors.white70)),
                          ]),
                        ),
                        Float(amp: 6, child: Icon(got == medals.length ? Icons.workspace_premium_rounded : Icons.emoji_events_rounded, size: 76, color: C.amber)),
                      ]),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 36),
              Reveal(
                child: Row(children: [
                  const Icon(Icons.military_tech_rounded, color: C.amber, size: 32),
                  const SizedBox(width: 10),
                  Text('الشارات', style: disp(30, c: Th.head)),
                ]),
              ),
              const SizedBox(height: 16),
              Grid(cols: 3, [
                for (var i = 0; i < medals.length; i++)
                  Reveal(delay: i * 90, child: _MedalCard(medals[i], medals[i].test(app), _accents[i % _accents.length])),
              ]),
            ]);
          },
        ),
      );
}

class _MedalCard extends StatelessWidget {
  final Medal m;
  final bool got;
  final Color accent;
  const _MedalCard(this.m, this.got, this.accent);
  @override
  Widget build(BuildContext context) => Lift(
        builder: (h) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: got ? paper : const Color(0xFFCDBFA9),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: got ? accent : C.line, width: got ? 2 : 1),
            boxShadow: [if (got) BoxShadow(color: accent.withAlpha(h ? 110 : 55), blurRadius: 36, offset: const Offset(0, 12))],
          ),
          child: Row(children: [
            AnimatedScale(
              scale: (got && h) ? 1.1 : 1,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(color: got ? accent : C.line, shape: BoxShape.circle),
                child: Icon(got ? m.icon : Icons.lock_outline_rounded, size: 32, color: got ? Colors.white : C.muted),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(m.title, style: disp(22))),
                  if (got) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.check_circle_rounded, size: 18, color: C.green),
                  ],
                ]),
                Text(m.hint, style: sans(15, c: C.muted)),
              ]),
            ),
          ]),
        ),
      );
}
