// «قضية إعراب»: ملف ثلاثي الأبعاد للطالب + قائمة القضايا في لوحة المستر
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'avatar.dart';
import 'core.dart';
import 'config.dart';
import 'scene.dart';

const _roles = ['فاعل', 'نائب فاعل', 'مفعول به', 'مبتدأ', 'خبر', 'اسم كان', 'خبر كان', 'اسم إن', 'خبر إن', 'نعت', 'حال', 'تمييز', 'مضاف إليه', 'اسم مجرور', 'ظرف', 'معطوف', 'بدل', 'توكيد', 'مفعول مطلق'];
const _kraft = Color(0xFFDDBB79);

class Case {
  final String id, sentence, answer, clue;
  final int suspect; // ترتيب الكلمة المتهمة في الجملة
  const Case(this.id, this.sentence, this.suspect, this.answer, this.clue);
  List<String> get words => sentence.trim().split(RegExp(r'\s+'));

  // ٤ اختيارات: الصح و٣ غلط
  List<String> get options {
    final r = math.Random(id.hashCode);
    final wrong = ['فاعل', 'مفعول به', 'مبتدأ', 'خبر', 'نعت', 'حال', 'مضاف إليه'].where((x) => !answer.contains(x) && !x.contains(answer)).toList()..shuffle(r);
    return [answer, ...wrong.take(3)]..shuffle(r);
  }
}

class CaseStore extends ChangeNotifier {
  // بتظهر لحد ما جدول cases يتعمل في Supabase
  List<Case> items = const [
    Case('d0', 'قرأ الطالبُ الدرسَ', 1, 'فاعل', 'هو اللي عمل القراءة، والضمة كشفته.'),
    Case('d1', 'فهم الطالبُ القاعدةَ', 2, 'مفعول به', 'الفهم وقع عليها، وعلامتها الفتحة.'),
    Case('d2', 'العلمُ نورٌ', 0, 'مبتدأ', 'بدأنا بيه الجملة، ومحتاج خبر يكمّل معناه.'),
  ];

  Future<void> load() async {
    if (!Config.live) return;
    try {
      final rows = await sb.from('cases').select().order('created_at');
      items = [for (final r in rows) Case('${r['id']}', '${r['sentence']}', (r['suspect'] as num).toInt(), '${r['answer']}', '${r['clue'] ?? ''}')];
      notifyListeners();
    } catch (_) {}
  }

  Future<String?> _write(Future<void> Function() f) async {
    try {
      await f();
      await load();
      return null;
    } catch (_) {
      return 'تعذّر الحفظ. اتأكد إنك شغّلت cases.sql في Supabase.';
    }
  }

  Future<String?> save(String? id, Map<String, dynamic> row) => _write(() async => id == null ? await sb.from('cases').insert(row) : await sb.from('cases').update(row).eq('id', id));
  Future<String?> remove(String id) => _write(() async => await sb.from('cases').delete().eq('id', id));
}

final caseStore = CaseStore();

Widget _pill(String t, Color bg, Color border, VoidCallback? tap) => Lift(
      dy: -3,
      onTap: tap,
      builder: (h) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: h && tap != null ? C.amber : border, width: 1.8)),
        child: Text(t, style: sans(16, w: FontWeight.w700)),
      ),
    );

BoxDecoration _sheet(Color c) => BoxDecoration(color: c, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Th.shadow, blurRadius: 26, offset: const Offset(8, 16))]);

class CaseFile extends StatefulWidget {
  const CaseFile({super.key});
  @override
  State<CaseFile> createState() => _CaseFileState();
}

class _CaseFileState extends State<CaseFile> {
  int i = 0;
  bool _flip = false; // القلبة بتشتغل بس لما الطالب يدوس «القضية الجاية»، مش وقت تحميل الصفحة
  final picks = <String, String>{};

  @override
  void initState() {
    super.initState();
    caseStore.load().then((_) {
      if (!mounted) return;
      final first = caseStore.items.indexWhere((c) => !app.solvedCases.contains(c.id));
      if (first > 0) setState(() => i = first);
    });
  }

  Widget _folder(Case c, int no, bool n) {
    final pick = picks[c.id];
    final solved = pick == c.answer;
    final words = c.words;
    return Stack(clipBehavior: Clip.none, children: [
      // ورق متراكم ورا الملف (العمق)
      Positioned.fill(top: 40, child: Transform.rotate(angle: .025, child: DecoratedBox(decoration: _sheet(const Color(0xFFC4A066))))),
      Positioned.fill(top: 40, child: Transform.rotate(angle: -.015, child: DecoratedBox(decoration: _sheet(const Color(0xFFEFDDB0))))),
      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        // لسان الملف
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          decoration: const BoxDecoration(color: _kraft, borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.folder_open_rounded, color: C.ink, size: 20),
            const SizedBox(width: 8),
            Text(prefs.isEn ? 'Case file $no' : 'ملف القضية رقم ${arNum(no)}', style: sans(15, w: FontWeight.w900)),
          ]),
        ),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(n ? 10 : 18),
          decoration: _sheet(_kraft),
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(n ? 14 : 34, n ? 56 : 40, n ? 14 : 34, 30),
              decoration: BoxDecoration(color: const Color(0xFFFFFAEC), borderRadius: BorderRadius.circular(6)),
              child: Column(children: [
                Text('مين المتهم؟', style: disp(n ? 26 : 32, h: 1.5)),
                Text('اقرا الدليل واكشف إعراب الكلمة الحمرا.', textAlign: TextAlign.center, style: sans(15, c: C.muted, h: 1.7)),
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(style: disp(n ? 30 : 46, h: 1.8), children: [
                    for (var k = 0; k < words.length; k++)
                      TextSpan(text: '${words[k]} ', style: k == c.suspect ? TextStyle(color: solved ? C.green : thread, fontWeight: FontWeight.w900) : null),
                  ]),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 18),
                Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
                  for (final o in c.options)
                    _pill(
                      o,
                      pick != o ? Colors.white : (solved ? const Color(0xFFE4F3E9) : const Color(0xFFFBE6E2)),
                      pick != o ? C.line : (solved ? C.green : C.red),
                      solved
                          ? null
                          : () {
                              setState(() => picks[c.id] = o);
                              if (o == c.answer) app.solveCase(c.id);
                            },
                    ),
                ]),
                if (pick != null && !solved) ...[
                  const SizedBox(height: 16),
                  Text('مش هو ده. بص على الحركة اللي في آخر الكلمة وجرّب تاني.', textAlign: TextAlign.center, style: sans(15, w: FontWeight.w700, c: C.red)),
                ],
                if (solved) ...[
                  const SizedBox(height: 22),
                  const Stamp('تم حل القضية', color: C.green),
                  const SizedBox(height: 12),
                  Text(c.clue, textAlign: TextAlign.center, style: sans(16, w: FontWeight.w700, h: 1.7)),
                  const SizedBox(height: 10),
                  if (app.solvedCases.contains(c.id))
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.emoji_events_rounded, color: C.amber),
                      const SizedBox(width: 6),
                      Text('اتسجلت في إنجازاتك', style: sans(14, w: FontWeight.w700, c: C.brown)),
                    ])
                  else if (!app.loggedIn)
                    TextButton.icon(onPressed: () => context.go('/auth'), icon: const Icon(Icons.login, color: C.brown), label: Text('سجّل دخولك عشان تتحسب في إنجازاتك', style: sans(14, w: FontWeight.w700, c: C.brown))),
                  if (caseStore.items.length > 1) ...[
                    const SizedBox(height: 14),
                    Btn('القضية الجاية', () => setState(() {
                      _flip = true;
                      i++;
                    }), icon: Icons.arrow_forward_rounded),
                  ],
                ],
              ]),
            ),
            PositionedDirectional(top: -34, end: 16, child: Transform.rotate(angle: .45, child: const Icon(Icons.attach_file_rounded, size: 58, color: Color(0xFF77716A)))),
            if (!solved) PositionedDirectional(top: 10, start: 10, child: Transform.scale(scale: .7, child: const Stamp('سري'))),
          ]),
        ),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([caseStore, app]),
        builder: (context, _) {
          final list = caseStore.items;
          if (list.isEmpty) return const SizedBox.shrink();
          final n = narrow(context);
          final k = i % list.length;
          return Wide(
            pad: n ? 32 : 56,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: Tilt(
                  max: .05,
                  // قلبة ثلاثية الأبعاد بين القضايا
                  child: AnimatedSwitcher(
                    duration: _flip ? const Duration(milliseconds: 600) : Duration.zero,
                    transitionBuilder: (child, a) => AnimatedBuilder(
                      animation: a,
                      child: child,
                      // قلبة هادية: زاوية أصغر وعمق أقل عشان الورقة ماتكبرش وتغطي اللي حواليها
                      builder: (_, ch) => Opacity(opacity: a.value, child: Transform(alignment: Alignment.center, transform: persp(0, (1 - a.value) * math.pi / 3, .0007), child: ch)),
                    ),
                    child: KeyedSubtree(key: ValueKey(list[k].id), child: _folder(list[k], k + 1, n)),
                  ),
                ),
              ),
            ),
          );
        },
      );
}

// ───────── لوحة المستر ─────────
class CasesAdmin extends StatefulWidget {
  const CasesAdmin({super.key});
  @override
  State<CasesAdmin> createState() => _CasesAdminState();
}

class _CasesAdminState extends State<CasesAdmin> {
  final sentence = TextEditingController(), clue = TextEditingController();
  int suspect = 0;
  String answer = _roles.first;
  String? editId, err;

  @override
  void initState() {
    super.initState();
    caseStore.load();
  }

  @override
  void dispose() {
    sentence.dispose();
    clue.dispose();
    super.dispose();
  }

  void _edit(Case? c) => setState(() {
        editId = c?.id;
        sentence.text = c?.sentence ?? '';
        clue.text = c?.clue ?? '';
        suspect = c?.suspect ?? 0;
        answer = c != null && _roles.contains(c.answer) ? c.answer : _roles.first;
        err = null;
      });

  Future<void> _save() async {
    if (sentence.text.trim().isEmpty) return setState(() => err = 'اكتب الجملة الأول.');
    final e = await caseStore.save(editId, {'sentence': sentence.text.trim(), 'suspect': suspect, 'answer': answer, 'clue': clue.text.trim()});
    if (!mounted) return;
    e == null ? _edit(null) : setState(() => err = e);
  }

  Future<void> _delete(Case c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(title: Text('حذف القضية؟', style: disp(22)), content: Text(c.sentence, style: sans(16)), actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: Text('إلغاء', style: sans(15))),
        TextButton(onPressed: () => Navigator.pop(d, true), child: Text('حذف', style: sans(15, w: FontWeight.w700, c: C.red))),
      ]),
    );
    if (ok != true) return;
    final e = await caseStore.remove(c.id);
    if (mounted) setState(() => err = e);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: caseStore,
        builder: (context, _) {
          final words = sentence.text.trim().isEmpty ? <String>[] : sentence.text.trim().split(RegExp(r'\s+'));
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Box(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(editId == null ? 'قضية جديدة' : 'تعديل القضية', style: disp(24)),
                const SizedBox(height: 14),
                TextField(controller: sentence, onChanged: (_) => setState(() => suspect = 0), decoration: fieldDec('اكتب الجملة بالتشكيل', icon: Icons.edit_note_rounded)),
                if (words.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('اضغط على الكلمة المتهمة:', style: sans(14, w: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (var k = 0; k < words.length; k++)
                      _pill(words[k], k == suspect ? const Color(0xFFFBE6E2) : Colors.white, k == suspect ? thread : C.line, () => setState(() => suspect = k)),
                  ]),
                ],
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: ValueKey('$editId$answer'),
                  value: answer,
                  items: [for (final r in _roles) DropdownMenuItem(value: r, child: Text(r, style: sans(16)))],
                  onChanged: (v) => answer = v!,
                  decoration: fieldDec('الإعراب الصحيح', icon: Icons.check_circle_outline),
                ),
                const SizedBox(height: 14),
                TextField(controller: clue, decoration: fieldDec('الدليل (يظهر بعد الحل)', icon: Icons.search_rounded)),
                if (err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(err!, style: sans(14, w: FontWeight.w700, c: C.red))),
                const SizedBox(height: 16),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  Btn('حفظ القضية', _save, small: true, icon: Icons.save_rounded),
                  if (editId != null) Btn('إلغاء', () => _edit(null), small: true, outline: true),
                ]),
              ]),
            ),
            const SizedBox(height: 20),
            for (final c in caseStore.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Box(
                  pad: 16,
                  child: Row(children: [
                    const Icon(Icons.folder_rounded, color: C.brown),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c.sentence, style: sans(17, w: FontWeight.w700)),
                        Text('«${c.suspect < c.words.length ? c.words[c.suspect] : ''}» : ${c.answer}', style: sans(14, c: C.muted)),
                      ]),
                    ),
                    IconButton(tooltip: tr('تعديل'), onPressed: () => _edit(c), icon: const Icon(Icons.edit_outlined, color: C.brown)),
                    IconButton(tooltip: tr('حذف'), onPressed: () => _delete(c), icon: const Icon(Icons.delete_outline, color: C.red)),
                  ]),
                ),
              ),
          ]);
        },
      );
}
