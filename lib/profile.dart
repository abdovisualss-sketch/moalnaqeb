import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core.dart';
import 'scene.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => Frame(
        path: '/profile',
        child: ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final n = narrow(context);
            final avg = app.results.isEmpty
                ? '—'
                : '${app.results.map((r) => r.score * 100 ~/ r.total).reduce((a, b) => a + b) ~/ app.results.length}٪';
            final avatar = Container(
              width: 104,
              height: 104,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: C.amber, shape: BoxShape.circle),
              child: Text((app.name ?? '؟').substring(0, 1), style: disp(46, w: FontWeight.w900)),
            );
            final info = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(app.name ?? '', style: disp(34, c: Colors.white)),
              Text(app.grade, style: sans(17, c: Colors.white70)),
              const SizedBox(height: 14),
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(color: C.amber, borderRadius: BorderRadius.circular(20)),
                  child: Text('المستوى ${app.level}', style: sans(14, w: FontWeight.w700)),
                ),
                const SizedBox(width: 14),
                Expanded(child: AnimBar(app.progress, bg: Colors.white24)),
              ]),
            ]);
            final out = Wrap(spacing: 10, runSpacing: 10, children: [
              if (app.isAdmin) Btn('لوحة المستر', () => context.go('/admin'), small: true),
              Btn('تسجيل الخروج', () async {
                final router = GoRouter.of(context);
                await app.signOut();
                router.go('/');
              }, outline: true, onDark: true, small: true),
            ]);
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
              padding: EdgeInsets.all(n ? 24 : 36),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [C.ink, Color(0xFF3B2714)]),
                borderRadius: BorderRadius.circular(36),
              ),
              child: n
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [avatar, const SizedBox(height: 20), info, const SizedBox(height: 20), out])
                  : Row(children: [avatar, const SizedBox(width: 28), Expanded(child: info), const SizedBox(width: 20), out]),
            );
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Reveal(child: head),
              const SizedBox(height: 20),
              Grid([
                for (final s in [('نقاط الخبرة', '${app.xp}'), ('دروس مكتملة', '${app.doneCount}'), ('اختبارات منجزة', '${app.results.length}'), ('متوسط الدرجات', avg)])
                  Reveal(delay: 100, child: _Stat(s.$1, s.$2)),
              ]),
              const SizedBox(height: 20),
              Grid(cols: 2, [
                Reveal(
                  delay: 150,
                  child: Box(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('كمّل من حيث وقفت', style: disp(24)),
                      const SizedBox(height: 8),
                      Text(
                        nx == null
                            ? (content.flat(app.grade).isEmpty ? 'لسه مفيش دروس لصفك.' : 'أنهيت كل الدروس المتاحة، أحسنت!')
                            : '${nx.title} — ${content.unitById(nx.unitId)?.title ?? ''}',
                        style: sans(17, c: C.muted),
                      ),
                      const SizedBox(height: 20),
                      Btn('كمّل الدرس', () => context.go(nx == null ? '/lesson?g=$gi' : '/lesson?g=$gi&l=${nx.id}')),
                    ]),
                  ),
                ),
                Reveal(
                  delay: 250,
                  child: Box(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('آخر النتائج', style: disp(24)),
                      const SizedBox(height: 12),
                      if (app.results.isEmpty) Text('لم تحل أي اختبار بعد — ابدأ بأول درس!', style: sans(16, c: C.muted)),
                      for (final r in app.results.reversed.take(4))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(children: [
                            Expanded(child: Text(r.title, style: sans(16, w: FontWeight.w700))),
                            Text('${r.score}/${r.total}', style: disp(20, c: C.brown)),
                          ]),
                        ),
                    ]),
                  ),
                ),
              ]),
            ]);
          },
        ),
      );
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat(this.label, this.value);
  @override
  Widget build(BuildContext context) => Lift(
        dy: -4,
        builder: (h) => Box(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: disp(40, w: FontWeight.w900, c: C.brown)),
            Text(label, style: sans(16, c: C.muted)),
          ]),
        ),
      );
}

class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});
  @override
  Widget build(BuildContext context) => Frame(
        path: '/achievements',
        child: ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final got = medals.where((m) => m.test(app)).length;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Reveal(child: Text('إنجازاتي', style: disp(46, w: FontWeight.w900, c: C.cream))),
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
                          Text('${app.level}', style: disp(36, w: FontWeight.w900)),
                        ]),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${100 - app.xp % 100} نقطة للمستوى التالي', style: disp(22)),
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
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('$got / ${medals.length}', style: disp(54, w: FontWeight.w900, c: C.amber)),
                        Text('شارات مكتسبة', style: sans(18, c: Colors.white70)),
                      ]),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 36),
              Reveal(child: Text('الشارات', style: disp(30, c: C.cream))),
              const SizedBox(height: 16),
              Grid(cols: 3, [for (var i = 0; i < medals.length; i++) Reveal(delay: i * 90, child: _MedalCard(medals[i], medals[i].test(app)))]),
            ]);
          },
        ),
      );
}

class _MedalCard extends StatelessWidget {
  final Medal m;
  final bool got;
  const _MedalCard(this.m, this.got);
  @override
  Widget build(BuildContext context) => Lift(
        builder: (h) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: got ? paper : const Color(0xFFBFB09A),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: got ? C.amber : C.line, width: got ? 2 : 1),
            boxShadow: [if (got) BoxShadow(color: C.amber.withAlpha(h ? 90 : 45), blurRadius: 36, offset: const Offset(0, 12))],
          ),
          child: Row(children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(color: got ? C.amber : C.line, shape: BoxShape.circle),
              child: Icon(got ? m.icon : Icons.lock_outline, size: 32, color: got ? C.ink : C.muted),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.title, style: disp(22)),
                Text(m.hint, style: sans(15, c: C.muted)),
              ]),
            ),
          ]),
        ),
      );
}
