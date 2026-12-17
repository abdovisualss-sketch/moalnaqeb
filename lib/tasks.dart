// «مهامي»: مهام بمواعيد وأولويات + تايمر تركيز (نسخة مصغّرة من TickTick)
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';
import 'avatar.dart';
import 'config.dart';
import 'core.dart';

DateTime _plus(int n) {
  final x = DateTime.now();
  return DateTime(x.year, x.month, x.day + n);
}

String _day(DateTime d) => d.toIso8601String().substring(0, 10);
String get _today => _day(_plus(0));
const _priColors = [C.muted, C.amber, C.red];
const _priNames = ['عادية', 'مهمة', 'عاجلة'];

// المهام بتتحفظ على الجهاز، وبتتزامن مع حساب الطالب (جدول todos)
class TodoStore extends ChangeNotifier {
  List<Map<String, dynamic>> items = [];
  bool synced = true;
  String? _uid;
  int _rev = 0;

  String get _key => 'todos_${_uid ?? 'demo'}';
  List<Map<String, dynamic>> _parse(Object? j) => [for (final e in j as List) Map<String, dynamic>.from(e as Map)];

  Future<void> load() async {
    final user = Config.live ? sb.auth.currentUser?.id : null;
    if (_uid != user) items = [];
    _uid = user;
    try {
      final p = await SharedPreferences.getInstance();
      items = _parse(jsonDecode(p.getString(_key) ?? '[]'));
      notifyListeners();
      if (user == null) return;
      if (p.getBool('${_key}_dirty') ?? false) return await save();
      final rev = _rev;
      final row = await sb.from('todos').select('items').eq('user_id', user).maybeSingle();
      if (rev != _rev || user != _uid) return;
      if (row != null) items = _parse(row['items']);
      synced = true;
      await p.setString(_key, jsonEncode(items));
    } catch (_) {
      synced = false;
    }
    notifyListeners();
  }

  Future<void> save() async {
    _rev++;
    notifyListeners();
    final key = _key, uid = _uid, data = jsonEncode(items);
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(key, data);
      if (uid == null) return;
      await p.setBool('${key}_dirty', true);
      await sb.from('todos').upsert({'user_id': uid, 'items': jsonDecode(data)});
      await p.setBool('${key}_dirty', false);
      synced = true;
    } catch (_) {
      synced = false;
    }
    notifyListeners();
  }
}

// تايمر التركيز (بومودورو): بيفضل شغال وإنت بتتنقل بين الصفحات
class FocusTimer extends ChangeNotifier {
  bool onBreak = false;
  int left = 25 * 60;
  String? task;
  Timer? _t;
  int workMin = 25, restMin = 5;
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final p = await SharedPreferences.getInstance();
      workMin = p.getInt('focus_work') ?? 25;
      restMin = p.getInt('focus_rest') ?? 5;
      if (!running) reset();
    } catch (_) {}
  }

  Future<void> setMinutes(bool rest, int v) async {
    final m = v.clamp(rest ? 1 : 5, rest ? 60 : 180);
    rest ? restMin = m : workMin = m;
    rest == onBreak ? reset() : notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setInt(rest ? 'focus_rest' : 'focus_work', m);
    } catch (_) {}
  }

  int get total => (onBreak ? restMin : workMin) * 60;
  bool get running => _t != null;

  void start() {
    if (running) return;
    final end = DateTime.now().add(Duration(seconds: left));
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      left = (end.difference(DateTime.now()).inMilliseconds / 1000).round();
      if (left <= 0) {
        onBreak = !onBreak;
        reset();
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void pause() {
    _t?.cancel();
    _t = null;
    notifyListeners();
  }

  void reset() {
    left = total;
    pause();
  }

  void focusOn(String t) {
    task = t;
    start();
    notifyListeners();
  }
}

final todos = TodoStore();
final focus = FocusTimer();

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});
  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  final input = TextEditingController();
  int view = 0, pri = 0;
  String? due = _today;

  @override
  void initState() {
    super.initState();
    todos.load();
    focus.load();
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void _add() {
    final t = input.text.trim();
    if (t.isEmpty) return;
    todos.items.add({'id': '${DateTime.now().microsecondsSinceEpoch}', 't': t, 'd': due, 'p': pri, 'done': false});
    input.clear();
    // بنفتح القائمة اللي المهمة نزلت فيها
    setState(() {
      view = due == null ? 2 : (due!.compareTo(_today) > 0 ? 1 : 0);
      pri = 0;
    });
    todos.save();
  }

  bool _match(Map m) {
    final done = m['done'] == true, d = m['d'] as String?;
    if (view == 3) return done;
    if (done) return false;
    if (view == 2) return true;
    if (d == null) return false;
    return view == 0 ? d.compareTo(_today) <= 0 : d.compareTo(_today) > 0;
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context, initialDate: _plus(0), firstDate: _plus(0), lastDate: _plus(365));
    if (d != null && mounted) setState(() => due = _day(d));
  }

  void _delete(Map<String, dynamic> m) {
    todos.items.remove(m);
    todos.save();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 4),
      content: Text('اتمسحت المهمة', style: sans(15, w: FontWeight.w700, c: Colors.white)),
      action: SnackBarAction(
        label: tr('تراجع'),
        onPressed: () {
          todos.items.add(m);
          todos.save();
        },
      ),
    ));
  }

  Widget _chip(String t, bool on, VoidCallback tap, {IconData? icon, Color color = C.brown}) => Lift(
        dy: -2,
        onTap: tap,
        builder: (h) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: on ? C.ink : Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: on || h ? C.amber : C.line)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 17, color: on ? C.amber : color), const SizedBox(width: 6)],
            Text(t, style: sans(14, w: FontWeight.w700, c: on ? Colors.white : C.ink)),
          ]),
        ),
      );

  Widget _addBox() {
    final custom = due != null && due != _today && due != _day(_plus(1));
    return Box(
      pad: 20,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(controller: input, onSubmitted: (_) => _add(), style: sans(16, w: FontWeight.w700), decoration: fieldDec('ضيف مهمة جديدة', icon: Icons.add_task_rounded)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          _chip('النهارده', due == _today, () => setState(() => due = _today), icon: Icons.today_rounded),
          _chip('بكرة', due == _day(_plus(1)), () => setState(() => due = _day(_plus(1))), icon: Icons.event_rounded),
          _chip(custom ? arNum(due!) : 'تاريخ', custom, _pickDate, icon: Icons.calendar_month_rounded),
          _chip('من غير ميعاد', due == null, () => setState(() => due = null), icon: Icons.event_busy_rounded),
          _chip(_priNames[pri], false, () => setState(() => pri = (pri + 1) % 3), icon: Icons.flag_rounded, color: _priColors[pri]),
          Btn('إضافة', _add, small: true, icon: Icons.add_rounded),
        ]),
      ]),
    );
  }

  Widget _row(Map<String, dynamic> m) {
    final done = m['done'] == true;
    final d = m['d'] as String?;
    final overdue = !done && d != null && d.compareTo(_today) < 0;
    final when = d == null ? null : (d == _today ? 'النهارده' : (d == _day(_plus(1)) ? 'بكرة' : arNum(d)));
    return Container(
      key: ValueKey(m['id']),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
      child: Row(children: [
        IconButton(
          onPressed: () {
            m['done'] = !done;
            todos.save();
          },
          icon: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? C.green : _priColors[(m['p'] as num?)?.toInt() ?? 0]),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(m['t'] as String, style: sans(16, w: FontWeight.w700, c: done ? C.muted : C.ink).copyWith(decoration: done ? TextDecoration.lineThrough : null)),
            if (when != null) Text(when, style: sans(13, c: overdue ? C.red : C.muted)),
          ]),
        ),
        if (!done) IconButton(tooltip: tr('ركّز عليها'), onPressed: () => focus.focusOn(m['t'] as String), icon: const Icon(Icons.timer_outlined, color: C.brown)),
        IconButton(tooltip: tr('حذف'), onPressed: () => _delete(m), icon: const Icon(Icons.delete_outline, color: C.muted)),
      ]),
    );
  }

  Widget _step(IconData ic, String label, int v, int step, bool rest) => Row(children: [
        Icon(ic, size: 20, color: C.brown),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: sans(14, w: FontWeight.w700))),
        IconButton(visualDensity: VisualDensity.compact, onPressed: () => focus.setMinutes(rest, v - step), icon: const Icon(Icons.remove_circle_outline, color: C.brown)),
        Text(arNum(v), style: sans(16, w: FontWeight.w900)),
        IconButton(visualDensity: VisualDensity.compact, onPressed: () => focus.setMinutes(rest, v + step), icon: const Icon(Icons.add_circle_outline, color: C.brown)),
      ]);

  Widget _timer(bool n) => Box(
        child: Column(children: [
          Icon(focus.onBreak ? Icons.coffee_rounded : Icons.timer_rounded, color: C.brown, size: 30),
          Text(focus.onBreak ? 'وقت الراحة' : 'وقت التركيز', style: disp(22)),
          if (focus.task != null) Text(focus.task!, textAlign: TextAlign.center, style: sans(14, c: C.muted)),
          const SizedBox(height: 16),
          AnimRing(
            v: focus.left / focus.total,
            size: n ? 130 : 180,
            fg: focus.onBreak ? C.green : C.amber,
            child: Text(arNum('${'${focus.left ~/ 60}'.padLeft(2, '0')}:${'${focus.left % 60}'.padLeft(2, '0')}'), style: disp(n ? 28 : 38)),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            Btn(focus.running ? 'إيقاف مؤقت' : 'ابدأ', focus.running ? focus.pause : focus.start, small: true, icon: focus.running ? Icons.pause_rounded : Icons.play_arrow_rounded),
            Btn('من جديد', focus.reset, small: true, outline: true, icon: Icons.replay_rounded),
          ]),
          const Divider(height: 28, color: C.line),
          _step(Icons.timer_outlined, 'دقايق التركيز', focus.workMin, 5, false),
          _step(Icons.coffee_outlined, 'دقايق الراحة', focus.restMin, 1, true),
        ]),
      );

  @override
  Widget build(BuildContext context) => Frame(
        path: '/tasks',
        child: ListenableBuilder(
          listenable: Listenable.merge([todos, focus]),
          builder: (context, _) {
            final n = narrow(context);
            final list = todos.items.where(_match).toList()..sort((a, b) => ((b['p'] as num?) ?? 0).compareTo((a['p'] as num?) ?? 0));
            final todays = todos.items.where((m) => m['d'] == _today).toList();
            final doneCount = todays.where((m) => m['done'] == true).length;
            final main = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _addBox(),
              const SizedBox(height: 20),
              ChipBar(const ['اليوم', 'القادم', 'الكل', 'المكتملة'], view, (i) => setState(() => view = i), icons: const [Icons.wb_sunny_outlined, Icons.upcoming_outlined, Icons.inbox_outlined, Icons.task_alt_rounded]),
              const SizedBox(height: 16),
              Box(
                pad: 16,
                child: list.isEmpty
                    ? Padding(padding: const EdgeInsets.all(20), child: Text('مفيش مهام هنا. ضيف أول مهمة من فوق.', textAlign: TextAlign.center, style: sans(16, c: C.muted)))
                    : Column(children: [for (final m in list) _row(m)]),
              ),
            ]);
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text('مهامي', style: disp(n ? 34 : 46, w: FontWeight.w900, c: Th.head, h: 1.5)),
                const SizedBox(width: 12),
                const Icon(Icons.checklist_rounded, color: C.amber, size: 40),
              ]),
              const SizedBox(height: 10),
              Text(
                todays.isEmpty
                    ? 'رتّب مذاكرتك وخلّصها حاجة حاجة.'
                    : (prefs.isEn ? '$doneCount of ${todays.length} done today' : 'خلّصت ${arNum(doneCount)} من ${arNum(todays.length)} من مهام النهارده'),
                style: sans(17, c: Th.fg2),
              ),
              if (todays.isNotEmpty) ...[const SizedBox(height: 10), AnimBar(doneCount / todays.length)],
              if (!todos.synced) Text('المهام محفوظة على الجهاز ده بس حاليًا.', style: sans(14, c: Th.accent)),
              const SizedBox(height: 20),
              if (n) ...[_timer(n), const SizedBox(height: 20), main] else
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 5, child: main), const SizedBox(width: 24), Expanded(flex: 2, child: _timer(n))]),
            ]);
          },
        ),
      );
}
