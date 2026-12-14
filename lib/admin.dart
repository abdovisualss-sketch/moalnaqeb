// لوحة المستر: إدارة الوحدات والدروس والاختبارات والألعاب + متابعة الطلاب.
// الصفحة نفسها محمية في الراوتر، والصلاحية الفعلية بتتفرض من القاعدة (RLS في supabase/schema.sql).
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'config.dart';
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
                _tag(Icons.sports_esports_outlined, l.game == null ? 'بدون لعبة' : (l.game!.type == 'match' ? 'لعبة مطابقة' : 'لعبة ترتيب جمل'), l.game != null),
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
              Text('لوحة المستر', style: disp(narrow(context) ? 34 : 46, w: FontWeight.w900, c: C.cream)),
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
              ]),
              const SizedBox(height: 20),
              tab == 0 ? _contentTab() : _studentsTab(),
            ]),
          );
        },
      );
}

// ───────── إضافة / تعديل درس ─────────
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
  late final TextEditingController quiz = TextEditingController(text: quizToText(widget.lesson?.quiz ?? const []));
  late final TextEditingController gameText = TextEditingController(text: gameToText(widget.lesson?.game));
  late String gameType = widget.lesson?.game?.type ?? 'none';
  bool busy = false;
  String? err;

  @override
  void dispose() {
    title.dispose();
    link.dispose();
    summary.dispose();
    quiz.dispose();
    gameText.dispose();
    super.dispose();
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
        quiz: parseQuiz(quiz.text),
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

  @override
  Widget build(BuildContext context) {
    final raw = link.text.trim();
    final vid = youtubeId(raw);
    final blocks = quiz.text.split(RegExp(r'\r?\n\s*\r?\n')).where((b) => b.trim().isNotEmpty).length;
    final qn = parseQuiz(quiz.text).length;
    final gameLines = gameText.text.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).length;
    final gn = gameType == 'none' ? 0 : (parseGame(gameType, gameText.text)?.items.length ?? 0);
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
                  'اكتب السؤال في سطر وتحته الاختيارات (كل اختيار في سطر)، وحط علامة * قبل الإجابة الصحيحة، وسيب سطر فاضي بين كل سؤال والتاني.',
                  style: sans(14, c: C.muted, h: 1.7),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.line)),
                  child: Text('ما إعراب كلمة (محمدٌ) في جملة: حضرَ محمدٌ؟\n*فاعل مرفوع\nمفعول به منصوب\nمبتدأ مرفوع', style: sans(14, c: C.muted, h: 1.7)),
                ),
                const SizedBox(height: 10),
                TextField(controller: quiz, minLines: 6, maxLines: 16, style: sans(15, w: FontWeight.w700, h: 1.7), decoration: fieldDec('الأسئلة', multiline: true), onChanged: (_) => setState(() {})),
                if (blocks == 0) _note('لو مفيش أسئلة، الطالب هيشوف "اختبار الدرس هيتضاف قريبًا".'),
                if (blocks > 0) _note('✓ تم التعرف على $qn سؤال'),
                if (blocks > qn) _note('${blocks - qn} سؤال مش متعرّف عليه: لازم اختيارين على الأقل وعلامة * قبل الإجابة الصحيحة.', bad: true),
                _h('لعبة الدرس'),
                DropdownButtonFormField<String>(
                  value: gameType,
                  items: [
                    for (final e in const {'none': 'بدون لعبة', 'match': 'مطابقة', 'order': 'ترتيب جمل'}.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value, style: sans(16, w: FontWeight.w700))),
                  ],
                  onChanged: (v) => setState(() => gameType = v ?? 'none'),
                  decoration: fieldDec('نوع اللعبة', icon: Icons.sports_esports_outlined),
                ),
                if (gameType != 'none') ...[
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
