// لوحة المستر: إدارة الوحدات والدروس والاختبارات والألعاب + متابعة الطلاب.
// الصفحة نفسها محمية في الراوتر، والصلاحية الفعلية بتتفرض من القاعدة (RLS في supabase/schema.sql).
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'config.dart';
import 'cases.dart';
import 'core.dart';

// ───────── نوافذ مساعدة ─────────
Future<String?> askText(BuildContext context, String title, {String initial = '', required String label}) =>
    showDialog<String>(context: context, builder: (c) => _TextDialog(title, initial, label));

class _TextDialog extends StatefulWidget {
  final String title, initial, label;
  const _TextDialog(this.title, this.initial, this.label);
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final TextEditingController ctl = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: C.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(widget.title, style: disp(24)),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: ctl,
            autofocus: true,
            style: sans(16, w: FontWeight.w700),
            decoration: fieldDec(widget.label),
            onSubmitted: (v) => Navigator.pop(context, v.trim()),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('إلغاء', style: sans(15, w: FontWeight.w700, c: C.muted))),
          TextButton(onPressed: () => Navigator.pop(context, ctl.text.trim()), child: Text('حفظ', style: sans(15, w: FontWeight.w700, c: C.brown))),
        ],
      );
}

Future<bool> confirmDelete(BuildContext context, String msg) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: C.cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text('تأكيد الحذف', style: disp(24)),
      content: Text(msg, style: sans(16, h: 1.7)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text('إلغاء', style: sans(15, w: FontWeight.w700, c: C.muted))),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text('حذف', style: sans(15, w: FontWeight.w700, c: C.red))),
      ],
    ),
  );
  return r ?? false;
}

// ───────── الصفحة ─────────
class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int tab = 0;
  late int g = math.max(0, grades.indexOf(app.grade));
  late Future<List<Student>> students = app.loadStudents();

  Future<void> _guard(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      if (!mounted) return;
      final m = '$e';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('تعذّر تنفيذ العملية: ${m.length > 140 ? m.substring(0, 140) : m}', style: sans(15, w: FontWeight.w700, c: Colors.white)),
      ));
    }
  }

  Future<void> _addUnit() async {
    final t = await askText(context, 'وحدة جديدة', label: 'اسم الوحدة');
    if (t == null || t.isEmpty) return;
    await _guard(() => content.saveUnit(grade: grades[g], title: t));
  }

  Future<void> _renameUnit(Unit u) async {
    final t = await askText(context, 'تعديل اسم الوحدة', initial: u.title, label: 'اسم الوحدة');
    if (t == null || t.isEmpty || t == u.title) return;
    await _guard(() => content.saveUnit(id: u.id, grade: u.grade, title: t));
  }

  Future<void> _deleteUnit(Unit u) async {
    final n = content.lessonsOf(u.id).length;
    final ok = await confirmDelete(context, 'هتتحذف وحدة "${u.title}"${n > 0 ? ' مع $n درس فيها' : ''}. مفيش رجوع.');
    if (ok) await _guard(() => content.deleteUnit(u.id));
  }

  Future<void> _deleteLesson(Lesson l) async {
    final ok = await confirmDelete(context, 'هيتحذف درس "${l.title}". مفيش رجوع.');
    if (ok) await _guard(() => content.deleteLesson(l.id));
  }

  Future<void> _editLesson(Unit u, Lesson? l) =>
      showDialog<void>(context: context, builder: (c) => _LessonDialog(unit: u, lesson: l));

  Widget _tag(IconData i, String t, bool on) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 16, color: on ? C.green : C.muted),
        const SizedBox(width: 4),
        Text(t, style: sans(13, c: C.muted)),
      ]);

  Widget _lessonRow(Unit u, Lesson l) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.title, style: sans(16, w: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(spacing: 14, runSpacing: 4, children: [
                _tag(Icons.play_circle_outline, l.videoId.isEmpty ? 'بدون فيديو' : 'فيديو', l.videoId.isNotEmpty),
                _tag(Icons.quiz_outlined, '${l.quiz.length} سؤال', l.quiz.isNotEmpty),
                _tag(Icons.sports_esports_outlined, l.game == null ? 'بدون لعبة' : switch (l.game!.type) { 'match' => 'لعبة مطابقة', 'link' => 'لعبة برابط', _ => 'لعبة ترتيب جمل' }, l.game != null),
              ]),
            ]),
          ),
          IconButton(tooltip: 'تعديل الدرس', onPressed: () => _editLesson(u, l), icon: const Icon(Icons.edit_outlined, color: C.brown)),
          IconButton(tooltip: 'حذف الدرس', onPressed: () => _deleteLesson(l), icon: const Icon(Icons.delete_outline, color: C.red)),
        ]),
      );

  Widget _unitBox(Unit u) => Box(
        pad: 20,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(u.title, style: disp(24))),
            IconButton(tooltip: 'تعديل اسم الوحدة', onPressed: () => _renameUnit(u), icon: const Icon(Icons.edit_outlined, color: C.brown)),
            IconButton(tooltip: 'حذف الوحدة', onPressed: () => _deleteUnit(u), icon: const Icon(Icons.delete_outline, color: C.red)),
          ]),
          const SizedBox(height: 8),
          if (content.lessonsOf(u.id).isEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('مفيش دروس في الوحدة دي لسه.', style: sans(15, c: C.muted))),
          for (final l in content.lessonsOf(u.id)) _lessonRow(u, l),
          const SizedBox(height: 6),
          Align(alignment: AlignmentDirectional.centerStart, child: Btn('إضافة درس', () => _editLesson(u, null), small: true)),
        ]),
      );

  Widget _contentTab() {
    final us = content.unitsOf(grades[g]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ChipBar(grades, g, (i) => setState(() => g = i)),
      const SizedBox(height: 18),
      Align(alignment: AlignmentDirectional.centerStart, child: Btn('إضافة وحدة', _addUnit, small: true)),
      const SizedBox(height: 18),
      if (us.isEmpty) Box(child: Text('مفيش وحدات للصف ده لسه. اضغط "إضافة وحدة" وابدأ بأول وحدة.', style: sans(16, c: C.muted))),
      for (final u in us) Padding(padding: const EdgeInsets.only(bottom: 18), child: _unitBox(u)),
    ]);
  }

  Widget _stat(String label, String value) => Box(
        pad: 20,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: disp(36, w: FontWeight.w900, c: C.brown)),
          Text(label, style: sans(15, c: C.muted)),
        ]),
      );

  Widget _studentRow(Student s) {
    final total = content.flat(s.grade).length;
    final ratio = total == 0 ? 0.0 : math.min(1.0, s.watched / total);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Lift(
        dy: -2,
        onTap: () => showDialog<void>(context: context, builder: (c) => _StudentDialog(s)),
        builder: (h) => AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: h ? C.amber : C.line, width: 1.6),
          ),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: C.amber, shape: BoxShape.circle),
              child: Text(s.name.substring(0, 1), style: disp(22, w: FontWeight.w900)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: sans(17, w: FontWeight.w700)),
                Text(s.grade, style: sans(14, c: C.muted)),
                const SizedBox(height: 8),
                AnimBar(ratio),
              ]),
            ),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('شاهد ${s.watched} من $total', style: sans(14, w: FontWeight.w700)),
              Text('أنهى ${s.done}', style: sans(14, c: C.muted)),
              Text(s.avg == null ? 'لا اختبارات' : 'متوسط ${s.avg}٪', style: sans(14, c: C.brown, w: FontWeight.w700)),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _studentsTab() => FutureBuilder<List<Student>>(
        future: students,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return Box(child: Text('جاري تحميل الطلاب...', style: sans(16, c: C.muted)));
          }
          if (snap.hasError) {
            return Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('تعذّر تحميل الطلاب. تأكد إنك داخل بإيميل المستر.', style: sans(16, c: C.red)),
                const SizedBox(height: 12),
                Btn('حاول تاني', () => setState(() => students = app.loadStudents()), small: true),
              ]),
            );
          }
          final list = snap.data ?? [];
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Grid(cols: 3, [
              _stat('عدد الطلاب', '${list.length}'),
              _stat('شاهدوا درس على الأقل', '${list.where((s) => s.watched > 0).length}'),
              _stat('أنهوا درس على الأقل', '${list.where((s) => s.done > 0).length}'),
            ]),
            const SizedBox(height: 18),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Btn('تحديث', () => setState(() => students = app.loadStudents()), small: true, outline: true, onDark: true),
            ),
            const SizedBox(height: 14),
            if (list.isEmpty) Box(child: Text('لسه مفيش طلاب سجّلوا.', style: sans(16, c: C.muted))),
            for (final s in list) _studentRow(s),
          ]);
        },
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([content, app]),
        builder: (context, _) {
          if (!app.isAdmin) {
            return Frame(path: '/admin', child: Box(child: Text('الصفحة دي للمستر فقط.', style: sans(17, c: C.muted))));
          }
          return Frame(
            path: '/admin',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('لوحة المستر', style: disp(narrow(context) ? 34 : 46, w: FontWeight.w900, c: Th.head)),
              const SizedBox(height: 16),
              if (!Config.live) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: C.amber)),
                  child: Text(
                    'وضع تجريبي: قاعدة البيانات لسه مش مربوطة. اللي بتضيفه بيضيع مع إعادة تحميل الصفحة، وبيانات الطلاب هنا وهمية للتجربة.',
                    style: sans(15, w: FontWeight.w700, c: C.amber, h: 1.7),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(children: [
                TabChip('المحتوى', tab == 0, () => setState(() => tab = 0)),
                const SizedBox(width: 10),
                TabChip('الطلاب', tab == 1, () => setState(() => tab = 1)),
                const SizedBox(width: 10),
                TabChip('القضايا', tab == 2, () => setState(() => tab = 2), icon: Icons.folder_rounded),
              ]),
              const SizedBox(height: 20),
              tab == 0 ? _contentTab() : (tab == 1 ? _studentsTab() : const CasesAdmin()),
            ]),
          );
        },
      );
}

// ───────── إضافة / تعديل درس ─────────
const _qTypes = {
  'mcq': ('اختيار من متعدد', Icons.radio_button_checked),
  'tf': ('صح وخطأ', Icons.rule_rounded),
  'essay': ('مقالي', Icons.notes_rounded),
};

// مسودة سؤال أثناء التعديل (زي نماذج Google Forms)
class _QDraft {
  String type; // mcq | tf | essay
  final TextEditingController q, extra; // extra = شرح الإجابة (اختياري/صح وخطأ) أو الإجابة النموذجية (مقالي)
  final List<TextEditingController> opts;
  int correct;
  _QDraft({this.type = 'mcq', String text = '', String extraText = '', List<String> options = const ['', ''], this.correct = 0})
      : q = TextEditingController(text: text),
        extra = TextEditingController(text: extraText),
        opts = [for (final o in options) TextEditingController(text: o)];

  factory _QDraft.from(Q x) => _QDraft(
        type: x.t,
        text: x.q,
        extraText: x.m,
        options: (x.essay || x.t == 'tf' || x.o.length < 2) ? const ['', ''] : x.o,
        correct: x.a < 0 ? 0 : x.a,
      );

  _QDraft copy() => _QDraft(type: type, text: q.text, extraText: extra.text, options: [for (final o in opts) o.text], correct: correct);

  void dispose() {
    q.dispose();
    extra.dispose();
    for (final o in opts) {
      o.dispose();
    }
  }
}

class _LessonDialog extends StatefulWidget {
  final Unit unit;
  final Lesson? lesson;
  const _LessonDialog({required this.unit, this.lesson});
  @override
  State<_LessonDialog> createState() => _LessonDialogState();
}

class _LessonDialogState extends State<_LessonDialog> {
  late final TextEditingController title = TextEditingController(text: widget.lesson?.title ?? '');
  late final TextEditingController link = TextEditingController(text: widget.lesson?.videoId ?? '');
  late final TextEditingController summary = TextEditingController(text: widget.lesson?.summary ?? '');
  late final TextEditingController gameText = TextEditingController(text: gameToText(widget.lesson?.game));
  late final List<_QDraft> qs = [for (final x in widget.lesson?.quiz ?? const <Q>[]) _QDraft.from(x)];
  late String gameType = widget.lesson?.game?.type ?? 'none';
  bool busy = false;
  String? err;

  @override
  void dispose() {
    title.dispose();
    link.dispose();
    summary.dispose();
    gameText.dispose();
    for (final d in qs) {
      d.dispose();
    }
    super.dispose();
  }

  // ── تعديل الأسئلة ──
  void _addQ(String type) => setState(() {
        qs.add(_QDraft(type: type));
        err = null;
      });

  Future<void> _removeQ(int i) async {
    final d = qs[i];
    final hasText = d.q.text.trim().isNotEmpty;
    if (hasText && !await confirmDelete(context, 'هيتحذف سؤال رقم ${i + 1}.')) return;
    setState(() => qs.removeAt(i));
    d.dispose();
  }

  void _move(int i, int dir) {
    final j = i + dir;
    if (j < 0 || j >= qs.length) return;
    setState(() {
      final x = qs.removeAt(i);
      qs.insert(j, x);
    });
  }

  void _dup(int i) => setState(() => qs.insert(i + 1, qs[i].copy()));

  void _setType(_QDraft d, String t) => setState(() {
        d.type = t;
        d.correct = t == 'tf' ? math.min(1, math.max(0, d.correct)) : (d.correct < d.opts.length ? d.correct : 0);
      });

  void _removeOpt(_QDraft d, int k) => setState(() {
        d.opts.removeAt(k).dispose();
        if (d.correct == k) {
          d.correct = 0;
        } else if (d.correct > k) {
          d.correct--;
        }
      });

  // بيحوّل المسودات لأسئلة حقيقية، ولو في مشكلة بيرجّع رسالة بالسؤال المقصود
  (List<Q>, String?) _collect() {
    final out = <Q>[];
    for (var i = 0; i < qs.length; i++) {
      final d = qs[i], n = i + 1;
      final text = d.q.text.trim(), extra = d.extra.text.trim();
      if (text.isEmpty) return (const [], 'سؤال $n: اكتب نص السؤال.');
      if (d.type == 'essay') {
        out.add(Q(text, const [], -1, t: 'essay', m: extra));
      } else if (d.type == 'tf') {
        out.add(Q(text, const ['صح', 'خطأ'], math.min(1, math.max(0, d.correct)), t: 'tf', m: extra));
      } else {
        final opts = <String>[];
        var a = -1;
        for (var k = 0; k < d.opts.length; k++) {
          final o = d.opts[k].text.trim();
          if (o.isEmpty) continue;
          if (k == d.correct) a = opts.length;
          opts.add(o);
        }
        if (opts.length < 2) return (const [], 'سؤال $n: محتاج اختيارين على الأقل.');
        if (a < 0) return (const [], 'سؤال $n: علّم الإجابة الصحيحة (لازم تكون اختيار مكتوب).');
        out.add(Q(text, opts, a, m: extra));
      }
    }
    return (out, null);
  }

  Future<void> _save() async {
    final t = title.text.trim();
    if (t.isEmpty) {
      setState(() => err = 'اكتب عنوان الدرس.');
      return;
    }
    final raw = link.text.trim();
    final vid = youtubeId(raw);
    if (raw.isNotEmpty && vid.isEmpty) {
      setState(() => err = 'رابط اليوتيوب مش مظبوط.');
      return;
    }
    final (quizList, qErr) = _collect();
    if (qErr != null) {
      setState(() => err = qErr);
      return;
    }
    if (gameType == 'link' && cleanUrl(gameText.text) == null) {
      setState(() => err = 'رابط اللعبة مش مظبوط. لازم يبدأ بـ https://');
      return;
    }
    setState(() {
      busy = true;
      err = null;
    });
    try {
      await content.saveLesson(Lesson(
        id: widget.lesson?.id ?? '',
        unitId: widget.unit.id,
        title: t,
        videoId: vid,
        summary: summary.text.trim(),
        quiz: quizList,
        game: gameType == 'none' ? null : parseGame(gameType, gameText.text),
      ));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          err = 'تعذّر الحفظ: $e';
        });
      }
    }
  }

  Widget _note(String t, {bool bad = false}) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(t, style: sans(13.5, w: FontWeight.w700, c: bad ? C.red : (t.startsWith('✓') ? C.green : C.muted), h: 1.6)),
      );

  Widget _h(String t) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 6),
        child: Text(t, style: disp(20)),
      );

  Widget _ib(IconData i, String tip, VoidCallback? on, {Color color = C.brown}) => IconButton(
        tooltip: tip,
        onPressed: on,
        visualDensity: VisualDensity.compact,
        icon: Icon(i, size: 21, color: on == null ? C.line : color),
      );

  Widget _tfTile(_QDraft d, int v, String t, IconData ic) {
    final isOn = d.correct == v;
    final col = v == 0 ? C.green : C.red;
    return Lift(
      dy: -2,
      onTap: () => setState(() => d.correct = v),
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isOn ? col.withAlpha(30) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isOn ? col : (h ? C.amber : C.line), width: 1.8),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(ic, color: isOn ? col : C.muted),
          const SizedBox(width: 8),
          Text(t, style: sans(17, w: FontWeight.w900, c: isOn ? col : C.ink)),
        ]),
      ),
    );
  }

  Widget _qCard(int i) {
    final d = qs[i];
    final isEssay = d.type == 'essay';
    return Container(
      key: ObjectKey(d),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: C.line, width: 1.4),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: C.ink, shape: BoxShape.circle),
            child: Text('${i + 1}', style: sans(15, w: FontWeight.w900, c: C.amber)),
          ),
          const Spacer(),
          _ib(Icons.arrow_upward_rounded, 'نقل لفوق', i == 0 ? null : () => _move(i, -1)),
          _ib(Icons.arrow_downward_rounded, 'نقل لتحت', i == qs.length - 1 ? null : () => _move(i, 1)),
          _ib(Icons.copy_rounded, 'تكرار السؤال', () => _dup(i)),
          _ib(Icons.delete_outline, 'حذف السؤال', () => _removeQ(i), color: C.red),
        ]),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: d.type,
          isExpanded: true,
          items: [
            for (final e in _qTypes.entries)
              DropdownMenuItem(
                value: e.key,
                child: Row(children: [
                  Icon(e.value.$2, size: 20, color: C.brown),
                  const SizedBox(width: 10),
                  Text(e.value.$1, style: sans(15, w: FontWeight.w700)),
                ]),
              ),
          ],
          onChanged: (v) {
            if (v != null) _setType(d, v);
          },
          decoration: fieldDec('نوع السؤال'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: d.q,
          minLines: 2,
          maxLines: 6,
          style: sans(16, w: FontWeight.w700, h: 1.6),
          decoration: fieldDec('نص السؤال', multiline: true),
          onChanged: (_) {
            if (err != null) setState(() => err = null);
          },
        ),
        const SizedBox(height: 12),
        if (d.type == 'mcq') ...[
          for (var k = 0; k < d.opts.length; k++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                IconButton(
                  tooltip: 'الإجابة الصحيحة',
                  onPressed: () => setState(() => d.correct = k),
                  icon: Icon(d.correct == k ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: d.correct == k ? C.green : C.muted),
                ),
                Expanded(
                  child: TextField(
                    controller: d.opts[k],
                    style: sans(15, w: FontWeight.w700),
                    decoration: fieldDec('الاختيار ${k + 1}'),
                    onChanged: (_) {
                      if (err != null) setState(() => err = null);
                    },
                  ),
                ),
                if (d.opts.length > 2) IconButton(tooltip: 'حذف الاختيار', onPressed: () => _removeOpt(d, k), icon: const Icon(Icons.close, size: 20, color: C.muted)),
              ]),
            ),
          if (d.opts.length < 6)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => setState(() => d.opts.add(TextEditingController())),
                icon: const Icon(Icons.add, color: C.brown),
                label: Text('إضافة اختيار', style: sans(14, w: FontWeight.w700, c: C.brown)),
              ),
            ),
          _note('دوس على الدايرة جنب الاختيار الصحيح علشان تحدد الإجابة الصحيحة.'),
        ],
        if (d.type == 'tf') ...[
          Row(children: [
            Expanded(child: Padding(padding: const EdgeInsetsDirectional.only(end: 10), child: _tfTile(d, 0, 'صح', Icons.check_circle_outline))),
            Expanded(child: _tfTile(d, 1, 'خطأ', Icons.cancel_outlined)),
          ]),
          _note('اختار هل العبارة صح ولا خطأ.'),
        ],
        if (isEssay) _note('السؤال المقالي مش بيتصحح تلقائي ومش بيتحسب في الدرجة. الطالب بيكتب إجابته وبعدين بيشوف الإجابة النموذجية.'),
        const SizedBox(height: 10),
        TextField(
          controller: d.extra,
          minLines: 1,
          maxLines: 5,
          style: sans(15, w: FontWeight.w700, h: 1.6),
          decoration: fieldDec(isEssay ? 'الإجابة النموذجية (بتظهر للطالب بعد ما يكتب إجابته)' : 'شرح الإجابة (اختياري، بيظهر بعد ما الطالب يجاوب)', multiline: true),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final raw = link.text.trim();
    final vid = youtubeId(raw);
    final gameLines = gameText.text.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).length;
    final gn = (gameType == 'none' || gameType == 'link') ? 0 : (parseGame(gameType, gameText.text)?.items.length ?? 0);
    final urlRaw = gameText.text.trim();
    final urlOk = cleanUrl(gameText.text) != null;
    final nMcq = qs.where((d) => d.type == 'mcq').length, nTf = qs.where((d) => d.type == 'tf').length, nEssay = qs.where((d) => d.type == 'essay').length;
    final n = narrow(context);

    return Dialog(
      backgroundColor: C.cream,
      insetPadding: EdgeInsets.symmetric(horizontal: n ? 12 : 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 6),
            child: Row(children: [
              Expanded(child: Text(widget.lesson == null ? 'درس جديد في "${widget.unit.title}"' : 'تعديل الدرس', style: disp(24))),
              IconButton(onPressed: busy ? null : () => Navigator.pop(context), icon: const Icon(Icons.close, color: C.muted)),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 10),
                TextField(controller: title, style: sans(16, w: FontWeight.w700), decoration: fieldDec('عنوان الدرس', icon: Icons.title), onChanged: (_) => setState(() => err = null)),
                const SizedBox(height: 14),
                TextField(
                  controller: link,
                  textDirection: TextDirection.ltr,
                  style: sans(15, w: FontWeight.w700),
                  decoration: fieldDec('رابط فيديو يوتيوب', icon: Icons.link, hint: 'https://www.youtube.com/watch?v=...'),
                  onChanged: (_) => setState(() => err = null),
                ),
                if (raw.isEmpty)
                  _note('سيبه فاضي لو مفيش فيديو دلوقتي.')
                else if (vid.isEmpty)
                  _note('الرابط مش مفهوم. الصق رابط الفيديو من يوتيوب.', bad: true)
                else
                  _note('✓ تم التعرف على الفيديو. هيظهر مدمج بنسبة 16:9 (1920×1080).'),
                _h('ملخص الدرس'),
                TextField(controller: summary, minLines: 4, maxLines: 10, style: body(16), decoration: fieldDec('اكتب الملخص هنا', multiline: true)),
                _h('أسئلة الاختبار'),
                Text(
                  'زي Google Forms: ضيف سؤال واختار نوعه (اختيار من متعدد، صح وخطأ، أو مقالي)، وعلّم الإجابة الصحيحة. وتقدر ترتّب الأسئلة وتكرّرها وتعدّلها وتحذفها في أي وقت.',
                  style: sans(14, c: C.muted, h: 1.7),
                ),
                const SizedBox(height: 12),
                if (qs.isEmpty) _note('مفيش أسئلة لسه. لو سيبتها فاضية الطالب هيشوف "اختبار الدرس هيتضاف قريبًا".'),
                for (var i = 0; i < qs.length; i++) _qCard(i),
                const SizedBox(height: 6),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  Btn('+ اختيار من متعدد', () => _addQ('mcq'), small: true, outline: true),
                  Btn('+ صح وخطأ', () => _addQ('tf'), small: true, outline: true),
                  Btn('+ مقالي', () => _addQ('essay'), small: true, outline: true),
                ]),
                if (qs.isNotEmpty)
                  _note('✓ ${qs.length} سؤال: $nMcq اختيار من متعدد، $nTf صح وخطأ، $nEssay مقالي${nEssay > 0 ? ' (المقالي مش بيتحسب في الدرجة)' : ''}'),
                _h('لعبة الدرس'),
                DropdownButtonFormField<String>(
                  value: gameType,
                  isExpanded: true,
                  items: [
                    for (final e in const {'none': 'بدون لعبة', 'link': 'رابط لعبة (Gemini أو أي موقع)', 'match': 'مطابقة', 'order': 'ترتيب جمل'}.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value, style: sans(16, w: FontWeight.w700))),
                  ],
                  onChanged: (v) => setState(() {
                    final nv = v ?? 'none';
                    if ((nv == 'link') != (gameType == 'link')) gameText.clear();
                    gameType = nv;
                    err = null;
                  }),
                  decoration: fieldDec('نوع اللعبة', icon: Icons.sports_esports_outlined),
                ),
                if (gameType == 'link') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: gameText,
                    textDirection: TextDirection.ltr,
                    style: sans(15, w: FontWeight.w700),
                    decoration: fieldDec('رابط اللعبة', icon: Icons.link, hint: 'https://...'),
                    onChanged: (_) => setState(() => err = null),
                  ),
                  if (urlRaw.isEmpty)
                    _note('اعمل اللعبة في Gemini وانسخ رابط المشاركة والصقه هنا. هتظهر للطالب بزرار "العب الآن" وتتفتح في صفحة جديدة.')
                  else if (!urlOk)
                    _note('الرابط مش مظبوط. لازم يبدأ بـ https://', bad: true)
                  else
                    _note('✓ تم التعرف على الرابط.'),
                ] else if (gameType != 'none') ...[
                  const SizedBox(height: 10),
                  Text(
                    gameType == 'match'
                        ? 'كل سطر: العبارة = اللي بتناسبها. مثال:\nحضرَ الطالبُ = الطالبُ فاعل مرفوع'
                        : 'كل سطر جملة صحيحة، والطالب هيرتّب كلماتها. مثال:\nحضرَ الطالبُ مبكرًا',
                    style: sans(14, c: C.muted, h: 1.7),
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: gameText, minLines: 4, maxLines: 12, style: sans(15, w: FontWeight.w700, h: 1.7), decoration: fieldDec('محتوى اللعبة', multiline: true), onChanged: (_) => setState(() {})),
                  if (gameLines > 0) _note('✓ تم التعرف على $gn سطر'),
                  if (gameLines > gn) _note('${gameLines - gn} سطر مش متعرّف عليه ${gameType == 'match' ? '(لازم علامة = بين الطرفين)' : '(لازم كلمتين على الأقل)'}.', bad: true),
                ],
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: Row(children: [
              Expanded(child: err == null ? const SizedBox.shrink() : Text(err!, style: sans(14, w: FontWeight.w700, c: C.red, h: 1.5))),
              const SizedBox(width: 12),
              Btn(busy ? 'جاري الحفظ...' : 'حفظ الدرس', busy ? () {} : _save),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ───────── تفاصيل طالب ─────────
class _StudentDialog extends StatelessWidget {
  final Student s;
  const _StudentDialog(this.s);

  @override
  Widget build(BuildContext context) {
    final ls = content.flat(s.grade);
    return Dialog(
      backgroundColor: C.cream,
      insetPadding: EdgeInsets.symmetric(horizontal: narrow(context) ? 12 : 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 6),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.name, style: disp(26)),
                  Text(s.grade, style: sans(15, c: C.muted)),
                  if (s.phone.isNotEmpty) SelectableText('الهاتف: ${s.phone}', style: sans(15, w: FontWeight.w700)),
                  if (s.governorate.isNotEmpty || s.address.isNotEmpty)
                    Text([s.governorate, s.address].where((e) => e.isNotEmpty).join(' - '), style: sans(15, c: C.muted)),
                ]),
              ),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: C.muted)),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('الدروس', style: disp(20)),
                const SizedBox(height: 10),
                if (ls.isEmpty) Text('مفيش دروس للصف ده لسه.', style: sans(15, c: C.muted)),
                for (final l in ls)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
                    child: Row(children: [
                      Expanded(child: Text(l.title, style: sans(16, w: FontWeight.w700))),
                      Icon((s.progress[l.id]?.watched ?? false) ? Icons.visibility : Icons.visibility_off_outlined, size: 20, color: (s.progress[l.id]?.watched ?? false) ? C.brown : C.muted),
                      const SizedBox(width: 4),
                      Text((s.progress[l.id]?.watched ?? false) ? 'شاهد' : 'لم يشاهد', style: sans(13, c: C.muted)),
                      const SizedBox(width: 14),
                      Icon((s.progress[l.id]?.done ?? false) ? Icons.check_circle : Icons.circle_outlined, size: 22, color: (s.progress[l.id]?.done ?? false) ? C.green : C.muted),
                      const SizedBox(width: 4),
                      Text((s.progress[l.id]?.done ?? false) ? 'أنهى' : 'لم ينهِ', style: sans(13, c: C.muted)),
                    ]),
                  ),
                const SizedBox(height: 14),
                Text('الاختبارات', style: disp(20)),
                const SizedBox(height: 10),
                if (s.results.isEmpty) Text('لسه ما حلّش أي اختبار.', style: sans(15, c: C.muted)),
                for (final r in s.results.reversed)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
                    child: Row(children: [
                      Expanded(child: Text(r.title, style: sans(16, w: FontWeight.w700))),
                      Text('${r.score}/${r.total}', style: disp(20, c: C.brown)),
                    ]),
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
