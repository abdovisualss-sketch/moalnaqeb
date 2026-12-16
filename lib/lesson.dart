import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'core.dart';
import 'game.dart';
import 'scene.dart';

class LessonPage extends StatefulWidget {
  final int? grade;
  final String? lessonId;
  const LessonPage({super.key, this.grade, this.lessonId});
  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  late int g;
  String? curId;
  int tab = 1; // 0 = قائمة الدروس (موبايل فقط) | 1 = الشرح | 2 = اختبار | 3 = لعبة

  int _clampGrade(int v) => math.min(math.max(v, 0), grades.length - 1);

  @override
  void initState() {
    super.initState();
    g = _clampGrade(widget.grade ?? grades.indexOf(app.grade));
    curId = widget.lessonId;
  }

  @override
  void didUpdateWidget(LessonPage old) {
    super.didUpdateWidget(old);
    if (widget.grade != old.grade || widget.lessonId != old.lessonId) {
      setState(() {
        if (widget.grade != null) g = _clampGrade(widget.grade!);
        curId = widget.lessonId;
        tab = 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([content, app]),
        builder: (context, _) => _page(context),
      );

  Widget _empty() {
    if (!content.loaded && content.error == null) {
      return Text('جاري تحميل الدروس...', style: sans(17, c: C.muted));
    }
    if (content.error != null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(content.error!, style: sans(17, c: C.red)),
        const SizedBox(height: 14),
        Btn('حاول تاني', content.load, small: true),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('لسه مفيش دروس للصف ده. هتتضاف قريبًا.', style: sans(17, c: C.muted)),
      if (app.isAdmin) ...[
        const SizedBox(height: 14),
        Btn('أضف الدروس من لوحة المستر', () => context.go('/admin'), small: true),
      ],
    ]);
  }

  Widget _curriculum(String grade, Lesson cur) {
    final us = content.unitsOf(grade);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('محتوى المنهج', style: disp(22)),
      const SizedBox(height: 10),
      for (final u in us) ...[
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 8),
          child: Text(u.title, style: sans(15, w: FontWeight.w700, c: C.brown)),
        ),
        for (final l in content.lessonsOf(u.id))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Lift(
              dy: -2,
              onTap: () => setState(() {
                curId = l.id;
                tab = 1;
              }),
              builder: (h) {
                final sel = l.id == cur.id, done = app.isDone(l.id);
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: sel ? C.ink : (h ? C.cream : Colors.transparent),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(children: [
                    Icon(
                      done ? Icons.check_circle : (sel ? Icons.play_circle_fill : Icons.circle_outlined),
                      color: sel ? C.amber : (done ? C.green : C.brown),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: AText(l.title, sans(16, w: FontWeight.w700, c: sel ? Colors.white : C.ink))),
                  ]),
                );
              },
            ),
          ),
      ],
    ]);
  }

  Widget _page(BuildContext context) {
    final n = narrow(context);
    final grade = grades[g];
    final flat = content.flat(grade);
    Lesson? cur = content.byId(curId ?? '');
    if (cur != null && content.unitById(cur.unitId)?.grade != grade) cur = null;
    cur ??= flat.isEmpty ? null : flat.first;

    final chips = ChipBar(grades, g, (i) => setState(() {
          g = i;
          curId = null;
          tab = 1;
        }));

    if (cur == null) {
      return Frame(
        path: '/lesson',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          chips,
          const SizedBox(height: 24),
          Box(child: _empty()),
        ]),
      );
    }

    final lesson = cur;
    final unit = content.unitById(lesson.unitId);
    final t = (!n && tab == 0) ? 1 : tab;
    final tabs = n ? ['الدروس', 'الشرح', 'اختبر نفسك', 'لعبة الدرس'] : ['الشرح', 'اختبر نفسك', 'لعبة الدرس'];
    final off = n ? 0 : 1;

    Widget body;
    switch (t) {
      case 0:
        body = Box(pad: 20, child: _curriculum(grade, lesson));
      case 2:
        body = QuizView(lesson);
      case 3:
        body = GameView(lesson.game);
      default:
        body = _Explain(lesson);
    }

    final mainCol = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      chips,
      const SizedBox(height: 18),
      Text('$grade  ›  ${unit?.title ?? ''}  ›  ${lesson.title}', style: sans(14, c: Colors.white70)),
      const SizedBox(height: 14),
      Reveal(key: ValueKey('v${lesson.id}'), child: LessonPlayer(key: ValueKey(lesson.id), lesson: lesson)),
      const SizedBox(height: 22),
      Wrap(spacing: 16, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(lesson.title, style: disp(n ? 26 : 34, c: C.cream)),
        DoneToggle(lesson),
      ]),
      const SizedBox(height: 16),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: TabChip(tabs[i], t == i + off, () => setState(() => tab = i + off)),
            ),
        ]),
      ),
      const SizedBox(height: 18),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, .04), end: Offset.zero).animate(a), child: c),
        ),
        child: KeyedSubtree(key: ValueKey('${lesson.id}-$t'), child: body),
      ),
    ]);

    return Frame(
      path: '/lesson',
      child: n
          ? mainCol
          : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: mainCol),
              const SizedBox(width: 28),
              SizedBox(width: 320, child: Box(pad: 20, child: _curriculum(grade, lesson))),
            ]),
    );
  }
}

// علامة "تم إنهاء الدرس" بنفس ستايل الموقع (كبسولة عنبرية)
class DoneToggle extends StatelessWidget {
  final Lesson l;
  const DoneToggle(this.l, {super.key});
  @override
  Widget build(BuildContext context) {
    final done = app.isDone(l.id);
    return Lift(
      dy: -2,
      onTap: () {
        if (!app.loggedIn) {
          context.go('/auth');
          return;
        }
        app.toggleDone(l.id);
      },
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: done ? C.amber : (h ? Colors.white12 : Colors.transparent),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: done ? C.amber : Colors.white54, width: 1.5),
          boxShadow: [if (done) BoxShadow(color: C.amber.withAlpha(90), blurRadius: 22, offset: const Offset(0, 8))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AnimatedScale(
            scale: done ? 1 : .85,
            duration: const Duration(milliseconds: 400),
            curve: Curves.elasticOut,
            child: Icon(done ? Icons.check_circle : Icons.circle_outlined, size: 22, color: done ? C.ink : Colors.white),
          ),
          const SizedBox(width: 8),
          AText(done ? 'تم إنهاء الدرس' : 'علّم الدرس كمكتمل', sans(15, w: FontWeight.w700, c: done ? C.ink : Colors.white)),
        ]),
      ),
    );
  }
}

// الفيديو: يوتيوب مدمج بنسبة 16:9 (يعني 1920×1080)
class LessonPlayer extends StatefulWidget {
  final Lesson lesson;
  const LessonPlayer({super.key, required this.lesson});
  @override
  State<LessonPlayer> createState() => _LessonPlayerState();
}

class _LessonPlayerState extends State<LessonPlayer> {
  YoutubePlayerController? c;
  StreamSubscription<YoutubePlayerValue>? _sub;

  @override
  void initState() {
    super.initState();
    final id = widget.lesson.videoId;
    if (id.isNotEmpty) {
      final ctrl = YoutubePlayerController.fromVideoId(
        videoId: id,
        autoPlay: false,
        params: const YoutubePlayerParams(showFullscreenButton: true, strictRelatedVideos: true),
      );
      c = ctrl;
      _sub = ctrl.listen((v) {
        if (v.playerState == PlayerState.playing) app.markWatched(widget.lesson.id);
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    c?.close();
    super.dispose();
  }

  Widget _placeholder() => Stack(fit: StackFit.expand, children: [
        Image.asset('assets/images/teacher.jpg', fit: BoxFit.cover, opacity: const AlwaysStoppedAnimation(.35)),
        Container(color: C.ink.withAlpha(150)),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Float(
              amp: 6,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(color: C.amber, shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded, size: 44, color: C.ink),
              ),
            ),
            const SizedBox(height: 14),
            Text('فيديو الدرس هيظهر هنا قريبًا', textAlign: TextAlign.center, style: sans(15, w: FontWeight.w700, c: Colors.white)),
          ]),
        ),
      ]);

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: AspectRatio(aspectRatio: 16 / 9, child: c != null ? YoutubePlayer(controller: c!) : _placeholder()),
      );
}

class _Explain extends StatelessWidget {
  final Lesson l;
  const _Explain(this.l);
  @override
  Widget build(BuildContext context) => Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('ملخص الدرس', style: disp(24)),
          const SizedBox(height: 12),
          Text(l.summary.isEmpty ? 'لسه مفيش ملخص للدرس ده.' : l.summary, style: body(18)),
        ]),
      );
}

class QuizView extends StatefulWidget {
  final Lesson l;
  const QuizView(this.l, {super.key});
  @override
  State<QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends State<QuizView> {
  int i = 0, score = 0;
  int? pick;
  bool shown = false; // للمقالي: اتعرضت الإجابة النموذجية
  bool done = false;
  final essay = TextEditingController();

  // الأسئلة اللي بتتحسب في الدرجة (المقالي مش بيتحسب)
  int get scored => widget.l.quiz.where((q) => !q.essay).length;

  @override
  void dispose() {
    essay.dispose();
    super.dispose();
  }

  Widget _opt(Q q, int k) {
    final answered = pick != null;
    final right = k == q.a;
    Color bg = Colors.white, bd = C.line;
    IconData? ic;
    if (answered && right) {
      bg = const Color(0xFFE4F3E9);
      bd = C.green;
      ic = Icons.check_circle;
    } else if (answered && pick == k) {
      bg = const Color(0xFFFBE6E2);
      bd = C.red;
      ic = Icons.cancel;
    }
    return Lift(
      dy: answered ? 0 : -2,
      onTap: answered
          ? null
          : () => setState(() {
                pick = k;
                if (right) score++;
              }),
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: (h && !answered) ? C.amber : bd, width: 1.6),
        ),
        child: Row(children: [
          Expanded(child: Text(q.o[k], style: sans(17, w: FontWeight.w700))),
          AnimatedScale(
            scale: ic == null ? 0 : 1,
            duration: const Duration(milliseconds: 400),
            curve: Curves.elasticOut,
            child: Icon(ic ?? Icons.check_circle, color: right ? C.green : C.red),
          ),
        ]),
      ),
    );
  }

  void _next() {
    final total = widget.l.quiz.length;
    if (i == total - 1) {
      if (scored > 0) app.finish(Result(widget.l.title, score, scored, widget.l.id));
      setState(() => done = true);
    } else {
      setState(() {
        i++;
        pick = null;
        shown = false;
        essay.clear();
      });
    }
  }

  String _kind(Q q) => q.essay ? 'سؤال مقالي' : (q.t == 'tf' ? 'صح أو خطأ' : 'اختيار من متعدد');

  Widget _note(String title, String text, Color col, IconData ic) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: col.withAlpha(28), borderRadius: BorderRadius.circular(16), border: Border.all(color: col.withAlpha(120))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(ic, color: col, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: sans(15, w: FontWeight.w900, c: col)),
              const SizedBox(height: 4),
              Text(text, style: sans(16, h: 1.7)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final qs = widget.l.quiz;
    if (qs.isEmpty) return Box(child: Text('اختبار هذا الدرس هيتضاف قريبًا.', style: sans(17, c: C.muted)));
    if (done) {
      final tot = scored;
      final r = tot == 0 ? 1.0 : score / tot;
      void again() => setState(() {
            i = 0;
            score = 0;
            pick = null;
            shown = false;
            essay.clear();
            done = false;
          });
      if (tot == 0) {
        return Box(
          child: Column(children: [
            const Stamp('أحسنت', color: C.green),
            const SizedBox(height: 22),
            Text('خلّصت الأسئلة المقالية', style: disp(26)),
            const SizedBox(height: 6),
            Text('الأسئلة المقالية للمراجعة بس ومش بتتحسب في الدرجة.', textAlign: TextAlign.center, style: sans(16, c: C.muted)),
            const SizedBox(height: 22),
            Btn('راجع الأسئلة تاني', again),
          ]),
        );
      }
      return Box(
        child: Column(children: [
          Stamp(r >= .6 ? 'تم حل القضية' : 'أعد التحقيق', color: r >= .6 ? C.green : thread),
          const SizedBox(height: 22),
          AnimRing(
            v: r,
            size: 170,
            fg: r >= .6 ? C.green : C.amber,
            child: Text('$score/$tot', style: disp(38, w: FontWeight.w900)),
          ),
          const SizedBox(height: 18),
          Text(r == 1 ? 'ممتاز! درجة كاملة' : (r >= .6 ? 'أحسنت! أنت على الطريق الصحيح' : 'حاول مرة أخرى بعد مراجعة الشرح'), style: disp(26)),
          const SizedBox(height: 6),
          Text('+${score * 10} نقطة خبرة', style: sans(17, w: FontWeight.w700, c: C.brown)),
          const SizedBox(height: 22),
          Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 12, children: [
            Btn('أعد الاختبار', again),
            Btn('إنجازاتي', () => context.go('/achievements'), outline: true),
          ]),
        ]),
      );
    }
    final q = qs[i];
    final answered = q.essay ? shown : pick != null;
    return Box(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text('سؤال ${i + 1} من ${qs.length}', style: sans(15, w: FontWeight.w700, c: C.muted)),
          const Spacer(),
          Text('$score نقطة', style: sans(15, w: FontWeight.w700, c: C.brown)),
        ]),
        const SizedBox(height: 10),
        AnimBar(i / qs.length),
        const SizedBox(height: 22),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: C.amber.withAlpha(40), borderRadius: BorderRadius.circular(20)),
            child: Text(_kind(q), style: sans(13, w: FontWeight.w700, c: C.brown)),
          ),
        ),
        const SizedBox(height: 12),
        Text(q.q, style: disp(26)),
        const SizedBox(height: 20),
        if (q.essay) ...[
          TextField(
            controller: essay,
            enabled: !shown,
            minLines: 4,
            maxLines: 10,
            style: sans(16, w: FontWeight.w700, h: 1.7),
            decoration: fieldDec('اكتب إجابتك هنا', multiline: true),
          ),
          const SizedBox(height: 14),
          if (!shown) Align(alignment: AlignmentDirectional.centerStart, child: Btn(q.m.isEmpty ? 'تم' : 'اعرض الإجابة النموذجية', () => setState(() => shown = true), small: true)),
          if (shown && q.m.isNotEmpty) _note('الإجابة النموذجية', q.m, C.green, Icons.check_circle_outline),
          if (shown && q.m.isEmpty) _note('تم', 'ده سؤال للمراجعة. قارن إجابتك بشرح المستر في الفيديو.', C.brown, Icons.edit_note_rounded),
        ] else ...[
          for (var k = 0; k < q.o.length; k++) Padding(padding: const EdgeInsets.only(bottom: 10), child: _opt(q, k)),
          if (pick != null && q.m.isNotEmpty) ...[
            const SizedBox(height: 4),
            _note('شرح الإجابة', q.m, C.brown, Icons.lightbulb_outline_rounded),
          ],
        ],
        const SizedBox(height: 14),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: AnimatedOpacity(
            opacity: answered ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: IgnorePointer(ignoring: !answered, child: Btn(i == qs.length - 1 ? (scored > 0 ? 'عرض النتيجة' : 'إنهاء') : 'التالي', _next)),
          ),
        ),
      ]),
    );
  }
}
