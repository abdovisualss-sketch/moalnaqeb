// النماذج + حالة التطبيق + التعامل مع Supabase (أو وضع تجريبي لو لسه مش مربوط).
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';

SupabaseClient get sb => Supabase.instance.client;

const grades = [
  'الأول الإعدادي',
  'الثاني الإعدادي',
  'الثالث الإعدادي',
  'الأول الثانوي (بكالوريا)',
  'الثاني الثانوي (بكالوريا)',
  'الثالث الثانوي (بكالوريا)',
  'الثانوية العامة (نظام قديم)',
];

const governorates = [
  'القاهرة',
  'الجيزة',
  'الإسكندرية',
  'الدقهلية',
  'البحر الأحمر',
  'البحيرة',
  'الفيوم',
  'الغربية',
  'الإسماعيلية',
  'المنوفية',
  'المنيا',
  'القليوبية',
  'الوادي الجديد',
  'السويس',
  'أسوان',
  'أسيوط',
  'بني سويف',
  'بورسعيد',
  'دمياط',
  'الشرقية',
  'جنوب سيناء',
  'كفر الشيخ',
  'مطروح',
  'الأقصر',
  'قنا',
  'شمال سيناء',
  'سوهاج',
];

// ───────── النماذج ─────────
// t: mcq = اختيار من متعدد | tf = صح وخطأ (الاختيارين: صح، خطأ) | essay = مقالي (من غير تصحيح تلقائي)
// m: شرح الإجابة (للاختياري وصح/خطأ) أو الإجابة النموذجية (للمقالي)
class Q {
  final String q;
  final List<String> o;
  final int a; // رقم الإجابة الصحيحة (-1 للمقالي)
  final String t, m;
  const Q(this.q, this.o, this.a, {this.t = 'mcq', this.m = ''});
  bool get essay => t == 'essay';
  Map<String, dynamic> toJson() => {'q': q, 'o': o, 'a': a, if (t != 'mcq') 't': t, if (m.isNotEmpty) 'm': m};
  factory Q.fromJson(Map<String, dynamic> j) => Q(
        j['q'] as String,
        [for (final x in ((j['o'] as List?) ?? const [])) '$x'],
        ((j['a'] ?? -1) as num).toInt(),
        t: '${j['t'] ?? 'mcq'}',
        m: '${j['m'] ?? ''}',
      );
}

// type: match = مطابقة (كل سطر: يمين = يسار) | order = ترتيب جمل (كل سطر جملة صحيحة) | link = رابط لعبة خارجية (items[0] = الرابط)
class Game {
  final String type;
  final List<String> items;
  const Game(this.type, this.items);
  Map<String, dynamic> toJson() => {'type': type, 'items': items};
  factory Game.fromJson(Map<String, dynamic> j) =>
      Game(j['type'] as String, [for (final x in (j['items'] as List)) '$x']);
}

class Unit {
  final String id, grade, title;
  final int position;
  const Unit(this.id, this.grade, this.title, this.position);
  factory Unit.fromJson(Map<String, dynamic> j) =>
      Unit(j['id'] as String, j['grade'] as String, j['title'] as String, ((j['position'] ?? 0) as num).toInt());
}

class Lesson {
  final String id, unitId, title, videoId, summary;
  final List<Q> quiz;
  final Game? game;
  final int position;
  const Lesson({
    this.id = '',
    required this.unitId,
    required this.title,
    this.videoId = '',
    this.summary = '',
    this.quiz = const [],
    this.game,
    this.position = 0,
  });

  Lesson at(String newId, int pos) => Lesson(
        id: newId,
        unitId: unitId,
        title: title,
        videoId: videoId,
        summary: summary,
        quiz: quiz,
        game: game,
        position: pos,
      );

  // بدون id وبدون position (بيتحددوا من القاعدة)
  Map<String, dynamic> toJson() => {
        'unit_id': unitId,
        'title': title,
        'video_id': videoId,
        'summary': summary,
        'quiz': [for (final q in quiz) q.toJson()],
        'game': game?.toJson(),
      };

  factory Lesson.fromJson(Map<String, dynamic> j) {
    final qs = (j['quiz'] as List?) ?? const [];
    final g = j['game'];
    return Lesson(
      id: j['id'] as String,
      unitId: j['unit_id'] as String,
      title: j['title'] as String,
      videoId: (j['video_id'] ?? '') as String,
      summary: (j['summary'] ?? '') as String,
      quiz: [for (final x in qs) Q.fromJson(Map<String, dynamic>.from(x as Map))],
      game: g == null ? null : Game.fromJson(Map<String, dynamic>.from(g as Map)),
      position: ((j['position'] ?? 0) as num).toInt(),
    );
  }
}

class Result {
  final String title, lessonId;
  final int score, total;
  const Result(this.title, this.score, this.total, [this.lessonId = '']);

  Map<String, dynamic> toJson() => {'title': title, 'score': score, 'total': total, if (lessonId.isNotEmpty) 'lesson_id': lessonId};

  factory Result.fromJson(Map<String, dynamic> j) => Result(
        '${j['title'] ?? ''}',
        (j['score'] as num?)?.toInt() ?? 0,
        (j['total'] as num?)?.toInt() ?? 0,
        '${j['lesson_id'] ?? ''}',
      );
}

// النتايج المحفوظة جوه البروفايل (عمود results)
List<Result> resultsFrom(Object? v) => [
      if (v is List)
        for (final x in v)
          if (x is Map) Result.fromJson(Map<String, dynamic>.from(x)),
    ];

class Progress {
  bool watched, done;
  Progress({this.watched = false, this.done = false});
}

class Student {
  final String id, name, grade;
  final DateTime? joined;
  final Map<String, Progress> progress;
  final List<Result> results;
  final String phone, governorate, address;
  const Student(this.id, this.name, this.grade, this.joined, this.progress, this.results,
      {this.phone = '', this.governorate = '', this.address = ''});
  int get watched => progress.values.where((p) => p.watched).length;
  int get done => progress.values.where((p) => p.done).length;
  int? get avg => results.isEmpty
      ? null
      : results.map((r) => r.total == 0 ? 0 : r.score * 100 ~/ r.total).reduce((a, b) => a + b) ~/ results.length;
}

// ───────── أدوات تحويل ما يكتبه المستر ─────────
String youtubeId(String input) {
  final s = input.trim();
  final ok = RegExp(r'^[A-Za-z0-9_-]{11}$');
  if (ok.hasMatch(s)) return s;
  final u = Uri.tryParse(s);
  if (u == null) return '';
  var id = '';
  if (u.host.contains('youtu.be') && u.pathSegments.isNotEmpty) {
    id = u.pathSegments.first;
  } else if ((u.queryParameters['v'] ?? '').isNotEmpty) {
    id = u.queryParameters['v']!;
  } else {
    final i = u.pathSegments.indexWhere((e) => e == 'embed' || e == 'shorts' || e == 'live');
    if (i >= 0 && i + 1 < u.pathSegments.length) id = u.pathSegments[i + 1];
  }
  return ok.hasMatch(id) ? id : '';
}

List<String> _lines(String t) => t.split(RegExp(r'\r?\n')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

// كل سؤال: سطر السؤال ثم الاختيارات، والإجابة الصحيحة تبدأ بـ *  — وبين الأسئلة سطر فاضي
List<Q> parseQuiz(String text) {
  final out = <Q>[];
  for (final block in text.split(RegExp(r'\r?\n\s*\r?\n'))) {
    final lines = _lines(block);
    if (lines.length < 3) continue;
    final opts = <String>[];
    var a = -1;
    for (final l in lines.skip(1)) {
      if (l.startsWith('*')) {
        a = opts.length;
        opts.add(l.substring(1).trim());
      } else {
        opts.add(l);
      }
    }
    if (a >= 0 && opts.length >= 2 && opts.length <= 6) out.add(Q(lines.first, opts, a));
  }
  return out;
}

String quizToText(List<Q> qs) => qs
    .map((q) => [q.q, for (var i = 0; i < q.o.length; i++) '${i == q.a ? '*' : ''}${q.o[i]}'].join('\n'))
    .join('\n\n');

(String, String)? splitPair(String l) {
  final i = l.indexOf('=');
  if (i <= 0) return null;
  final a = l.substring(0, i).trim(), b = l.substring(i + 1).trim();
  return (a.isEmpty || b.isEmpty) ? null : (a, b);
}

// بيرجّع الرابط لو صالح (http/https)، غير كده null
String? cleanUrl(String text) {
  final t = text.trim().split(RegExp(r'\s+')).first;
  final u = Uri.tryParse(t);
  if (u == null || (u.scheme != 'https' && u.scheme != 'http') || !u.host.contains('.')) return null;
  return t;
}

Game? parseGame(String type, String text) {
  if (type == 'link') {
    final u = cleanUrl(text);
    return u == null ? null : Game('link', [u]);
  }
  if (type != 'match' && type != 'order') return null;
  final items = <String>[];
  for (final l in _lines(text)) {
    if (type == 'match' ? splitPair(l) != null : l.split(RegExp(r'\s+')).length >= 2) items.add(l);
  }
  return items.isEmpty ? null : Game(type, items);
}

String gameToText(Game? g) => g == null ? '' : g.items.join('\n');

// ───────── المحتوى: الوحدات والدروس ─────────
String _id() => DateTime.now().microsecondsSinceEpoch.toString();
int _next(Iterable<int> xs) => xs.isEmpty ? 0 : xs.reduce(math.max) + 1;

class ContentStore extends ChangeNotifier {
  List<Unit> units = [];
  List<Lesson> lessons = [];
  bool loaded = false;
  String? error;

  List<Unit> unitsOf(String grade) => units.where((u) => u.grade == grade).toList()..sort((a, b) => a.position.compareTo(b.position));
  List<Lesson> lessonsOf(String unitId) => lessons.where((l) => l.unitId == unitId).toList()..sort((a, b) => a.position.compareTo(b.position));
  List<Lesson> flat(String grade) => [for (final u in unitsOf(grade)) ...lessonsOf(u.id)];

  Lesson? byId(String id) {
    for (final l in lessons) {
      if (l.id == id) return l;
    }
    return null;
  }

  Unit? unitById(String id) {
    for (final u in units) {
      if (u.id == id) return u;
    }
    return null;
  }

  Future<void> load() async {
    error = null;
    if (!Config.live) {
      if (!loaded) _seed();
      loaded = true;
      notifyListeners();
      return;
    }
    try {
      final u = await sb.from('units').select().order('position');
      final l = await sb.from('lessons').select().order('position');
      units = [for (final r in u) Unit.fromJson(r)];
      lessons = [for (final r in l) Lesson.fromJson(r)];
      loaded = true;
    } catch (e) {
      if (!loaded && lessons.isEmpty) _seed();
      error = 'تعذّر تحميل الدروس، تأكد من الاتصال وحاول تاني.';
    }
    notifyListeners();
  }

  Future<void> saveUnit({String id = '', required String grade, required String title}) async {
    if (id.isEmpty) {
      final Map<String, dynamic> row = {'grade': grade, 'title': title, 'position': _next(unitsOf(grade).map((u) => u.position))};
      final Map<String, dynamic> saved = Config.live ? await sb.from('units').insert(row).select().single() : {...row, 'id': _id()};
      units = [...units, Unit.fromJson(saved)];
    } else {
      if (Config.live) await sb.from('units').update({'title': title}).eq('id', id);
      units = [for (final u in units) if (u.id == id) Unit(u.id, u.grade, title, u.position) else u];
    }
    notifyListeners();
  }

  Future<void> deleteUnit(String id) async {
    if (Config.live) await sb.from('units').delete().eq('id', id);
    units = units.where((u) => u.id != id).toList();
    lessons = lessons.where((l) => l.unitId != id).toList();
    notifyListeners();
  }

  Future<void> saveLesson(Lesson l) async {
    final Map<String, dynamic> row = l.toJson();
    if (l.id.isEmpty) {
      row['position'] = _next(lessonsOf(l.unitId).map((x) => x.position));
      final Map<String, dynamic> saved = Config.live ? await sb.from('lessons').insert(row).select().single() : {...row, 'id': _id()};
      lessons = [...lessons, Lesson.fromJson(saved)];
    } else {
      if (Config.live) await sb.from('lessons').update(row).eq('id', l.id);
      lessons = [for (final x in lessons) if (x.id == l.id) l.at(l.id, x.position) else x];
    }
    notifyListeners();
  }

  Future<void> deleteLesson(String id) async {
    if (Config.live) await sb.from('lessons').delete().eq('id', id);
    lessons = lessons.where((l) => l.id != id).toList();
    notifyListeners();
  }

  void _seed() {
    units = [const Unit('u1', 'الثالث الإعدادي', 'النحو', 0)];
    lessons = [
      const Lesson(id: 'l1', unitId: 'u1', title: 'مقدمة الوحدة', summary: 'تمهيد للوحدة وأهدافها. أضف ملخص الدرس هنا.', position: 0),
      const Lesson(
        id: 'l2',
        unitId: 'u1',
        title: 'الفاعل',
        summary: 'الفاعل اسم مرفوع يأتي بعد فعل مبني للمعلوم، ويدل على من قام بالفعل أو اتصف به، مثل: حضرَ الطالبُ. '
            'وعلامات رفعه: الضمة في المفرد وجمع التكسير وجمع المؤنث السالم، والألف في المثنى، والواو في جمع المذكر السالم.',
        position: 1,
        quiz: [
          Q('ما إعراب كلمة (محمدٌ) في جملة: حضرَ محمدٌ؟', ['فاعل مرفوع', 'مفعول به منصوب', 'مبتدأ مرفوع', 'نائب فاعل'], 0),
          Q('الفاعل اسم مرفوع يأتي بعد فعل …', ['مبني للمعلوم', 'مبني للمجهول', 'حرف جر', 'حرف عطف'], 0),
          Q('أي الجمل التالية تحتوي على فاعل؟', ['نجحَ الطالبُ', 'الطالبُ مجتهدٌ', 'إنَّ العلمَ نورٌ', 'في الدار رجلٌ'], 0),
          Q('ما علامة رفع الفاعل في: جاءَ المعلمونَ؟', ['الواو لأنه جمع مذكر سالم', 'الضمة الظاهرة', 'الألف لأنه مثنى', 'الياء لأنه جمع'], 0),
          Q('ما الفاعل في جملة: كتبَ الطالبُ الدرسَ؟', ['الطالبُ', 'الدرسَ', 'كتبَ', 'لا يوجد فاعل'], 0),
        ],
        game: Game('match', ['حضرَ الطالبُ = الطالبُ فاعل مرفوع', 'كتبَ الطالبُ الدرسَ = الدرسَ مفعول به منصوب', 'الطالبُ مجتهدٌ = الطالبُ مبتدأ مرفوع']),
      ),
      const Lesson(id: 'l3', unitId: 'u1', title: 'نائب الفاعل', summary: 'سيُضاف ملخص الدرس هنا.', position: 2),
      const Lesson(id: 'l4', unitId: 'u1', title: 'المبتدأ والخبر', summary: 'سيُضاف ملخص الدرس هنا.', position: 3),
    ];
  }
}

final content = ContentStore();

// ───────── حالة المستخدم ─────────
class AppState extends ChangeNotifier {
  String? name, email;
  String grade = 'الثالث الإعدادي';
  String phone = '';
  String governorate = 'القاهرة';
  String address = '';
  String? avatarUrl; // رابط صورة الطالب في Supabase Storage (محفوظ في بيانات حسابه)
  Uint8List? avatarBytes; // الصورة اللي لسه رافعها (للعرض الفوري وللوضع التجريبي)
  bool isAdmin = false;
  int xp = 0;
  final results = <Result>[];
  final lessonProgress = <String, Progress>{};

  StreamSubscription<AuthState>? _authSub;
  Future<void>? _loading;
  // رقم الطالب اللي بروفايله اتحمّل بنجاح: مانكتبش في القاعدة قبلها عشان مانمسحش نقاطه ببيانات فاضية
  String? _uid;
  // الحساب اتحمّل بالكامل (عشان الراوتر ما يحكمش قبل ما البيانات توصل)، وهل الدخول كان بجوجل
  bool _ready = false, _viaGoogle = false;

  bool get loggedIn => name != null;
  // أول دخول بجوجل ولسه مكمّلش بياناته (الهاتف مطلوب زي التسجيل بالإيميل). المستر مستثنى.
  bool get needsProfile => _ready && _viaGoogle && !isAdmin && phone.trim().isEmpty;
  int get level => xp ~/ 100 + 1;
  double get progress => (xp % 100) / 100;
  int get doneCount => lessonProgress.values.where((p) => p.done).length;
  String get fullLocation => address.trim().isEmpty ? governorate : '$governorate - ${address.trim()}';

  bool isDone(String lessonId) => lessonProgress[lessonId]?.done ?? false;

  void _bg(Future<void> Function() f) {
    if (!Config.live) return;
    unawaited(f().catchError((Object _) {}));
  }

  Future<void> init() async {
    if (!Config.live) return;
    // لو الطالب شال «ابقَني مسجّل الدخول» بنخرّجه أول ما التطبيق يتفتح من جديد
    try {
      final p = await SharedPreferences.getInstance();
      if (!(p.getBool('keep_login') ?? true)) await sb.auth.signOut();
    } catch (_) {}
    _authSub = sb.auth.onAuthStateChange.listen((data) {
      final user = data.session?.user;
      if (data.event == AuthChangeEvent.signedOut) {
        _clear();
        notifyListeners();
      } else if (user != null && user.id != _uid) {
        unawaited(loadProfile());
      }
    }, onError: (Object _) {});
    if (sb.auth.currentSession != null) await loadProfile();
  }

  // لو فيه تحميل شغال بالفعل، بنستناه بدل ما نبدأ واحد تاني
  Future<void> loadProfile() => _loading ??= _loadProfile().whenComplete(() => _loading = null);

  Future<void> _loadProfile() async {
    final u = sb.auth.currentUser;
    if (u == null) return;
    final meta = u.userMetadata ?? const <String, dynamic>{};
    _viaGoogle = '${u.appMetadata['provider'] ?? ''}' == 'google';
    String pick(Object? a, Object? b, String fallback) {
      for (final v in [a, b]) {
        final s = '${v ?? ''}'.trim();
        if (s.isNotEmpty) return s;
      }
      return fallback;
    }

    email = u.email;
    final mailName = u.email?.split('@').first ?? 'طالبنا';
    name ??= pick(meta['name'], null, mailName);
    final au = '${meta['avatar_url'] ?? ''}'.trim();
    avatarUrl = au.isEmpty ? null : au;
    avatarBytes = null;
    try {
      final row = await sb.from('profiles').select().eq('id', u.id).maybeSingle();
      final p = row ?? const <String, dynamic>{};
      name = pick(p['name'], meta['name'], mailName);
      grade = pick(p['grade'], meta['grade'], 'الثالث الإعدادي');
      phone = pick(p['phone'], meta['phone'], '');
      governorate = pick(p['governorate'], meta['governorate'], 'القاهرة');
      address = pick(p['address'], meta['address'], '');
      final saved = resultsFrom(p['results']);
      results
        ..clear()
        ..addAll(saved);
      xp = (p['xp'] as num?)?.toInt() ?? 0;
      _uid = u.id;
      if (row == null) await _syncProfile();
    } catch (_) {}
    try {
      final cs = await sb.from('case_solves').select('case_id').eq('user_id', u.id);
      solvedCases
        ..clear()
        ..addAll([for (final r in cs) '${r['case_id']}']);
    } catch (_) {}
    try {
      isAdmin = (await sb.rpc('is_admin')) == true;
    } catch (_) {
      isAdmin = false;
    }
    try {
      final pr = await sb.from('lesson_progress').select().eq('user_id', u.id);
      lessonProgress.clear();
      for (final r in pr) {
        lessonProgress['${r['lesson_id']}'] = Progress(watched: r['watched'] == true, done: r['done'] == true);
      }
    } catch (_) {}
    if (results.isEmpty) {
      try {
        final qr = await sb.from('quiz_results').select().eq('user_id', u.id).order('created_at');
        results.addAll([for (final r in qr) Result.fromJson(r)]);
        xp = math.max(xp, results.fold<int>(0, (s, r) => s + r.score * 10));
      } catch (_) {}
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> _syncProfile() async {
    final u = sb.auth.currentUser;
    if (u == null || u.id != _uid) return;
    await sb.from('profiles').upsert({
      'id': u.id,
      'name': name,
      'grade': grade,
      'phone': phone,
      'governorate': governorate,
      'address': address,
      'xp': xp,
      'results': [for (final r in results) r.toJson()],
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  // أول دخول بجوجل: الطالب بيكمّل الاسم والصف والهاتف والمحافظة. بيرجّع نص الخطأ، أو null لو تمام.
  Future<String?> completeProfile({
    required String name,
    required String grade,
    required String phone,
    required String governorate,
    String address = '',
  }) async {
    final u = sb.auth.currentUser;
    if (!Config.live || u == null || u.id != _uid) return _offline;
    final oName = this.name, oGrade = this.grade, oPhone = this.phone, oGov = this.governorate, oAddr = this.address;
    this.name = name.trim();
    this.grade = grade;
    this.phone = phone.trim();
    this.governorate = governorate;
    this.address = address.trim();
    try {
      await _syncProfile();
    } catch (_) {
      this.name = oName;
      this.grade = oGrade;
      this.phone = oPhone;
      this.governorate = oGov;
      this.address = oAddr;
      return _offline;
    }
    notifyListeners();
    return null;
  }

  String _authMsg(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
    if (m.contains('already registered') || m.contains('user already exists')) return 'هذا البريد مسجل مسبقاً، جرّب تسجيل الدخول.';
    if (m.contains('not confirmed')) return 'أكّد بريدك الإلكتروني الأول من الرسالة اللي وصلتك.';
    if (m.contains('token has expired')) return 'الكود غير صحيح أو انتهت صلاحيته.';
    if (m.contains('rate limit') || m.contains('security purposes')) return 'محاولات كتير. استنى شوية وجرّب تاني.';
    if (m.contains('different from')) return 'اختار كلمة سر مختلفة عن القديمة.';
    if (m.contains('not authorized') || m.contains('error sending')) return 'تعذّر إرسال الإيميل. حاول تاني بعد شوية.';
    if (m.contains('password')) return 'كلمة المرور ضعيفة، لازم ٦ حروف على الأقل.';
    return e.message;
  }

  static const _offline = 'تعذر الاتصال بالخادم، تأكد من الإنترنت أو إعدادات Supabase.';

  void _demoLogin(String n, String? g, String mail) {
    name = n.isNotEmpty ? n : mail.split('@').first;
    email = mail;
    if (g != null) grade = g;
    isAdmin = mail.toLowerCase() == Config.demoAdminEmail.toLowerCase();
    notifyListeners();
  }

  // بترجع نص الخطأ، أو null لو نجحت
  Future<String?> signUp(String n, String g, String mail, String pass,
      {String phone = '', String governorate = 'القاهرة', String address = ''}) async {
    mail = mail.trim().toLowerCase();
    if (!Config.live) {
      this.phone = phone;
      this.governorate = governorate;
      this.address = address;
      _demoLogin(n, g, mail);
      return null;
    }
    try {
      final r = await sb.auth.signUp(
        email: mail,
        password: pass,
        data: {'name': n, 'grade': g, 'phone': phone, 'governorate': governorate, 'address': address},
      );
      if (r.session == null) {
        try {
          await sb.auth.signInWithPassword(email: mail, password: pass);
        } catch (_) {
          return 'بعتنالك رسالة تأكيد على بريدك. أكّده وبعدين سجّل الدخول.';
        }
      }
      await loadProfile();
      return null;
    } on AuthException catch (e) {
      return _authMsg(e);
    } catch (_) {
      return _offline;
    }
  }

  Future<String?> signIn(String mail, String pass) async {
    mail = mail.trim().toLowerCase();
    if (!Config.live) {
      _demoLogin('', null, mail);
      return null;
    }
    try {
      await sb.auth.signInWithPassword(email: mail, password: pass);
      await loadProfile();
      return null;
    } on AuthException catch (e) {
      return _authMsg(e);
    } catch (_) {
      return _offline;
    }
  }

  Future<void> setKeepLogin(bool v) async {
    try {
      await (await SharedPreferences.getInstance()).setBool('keep_login', v);
    } catch (_) {}
  }

  // ───── نسيت كلمة السر: كود على الإيميل ثم كلمة سر جديدة ─────
  Future<String?> _authCall(Future<void> Function() f) async {
    if (!Config.live) return _offline;
    try {
      await f();
      return null;
    } on AuthException catch (e) {
      return _authMsg(e);
    } catch (_) {
      return _offline;
    }
  }

  Future<String?> sendResetCode(String mail) => _authCall(() => sb.auth.resetPasswordForEmail(mail.trim().toLowerCase()));

  Future<String?> verifyResetCode(String mail, String code) {
    // الكيبورد العربي ممكن يكتب ٠-٩
    final token = code.trim().replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}');
    return _authCall(() => sb.auth.verifyOTP(email: mail.trim().toLowerCase(), token: token, type: OtpType.recovery));
  }

  Future<String?> setNewPassword(String pass) => _authCall(() async {
        await sb.auth.updateUser(UserAttributes(password: pass));
        await loadProfile();
      });

  // «قضية إعراب»: كل قضية بتتحسب مرة واحدة (+10 نقاط)
  final solvedCases = <String>{};
  Future<void> solveCase(String id) async {
    if (!loggedIn || solvedCases.contains(id)) return;
    try {
      if (Config.live) await sb.from('case_solves').insert({'user_id': sb.auth.currentUser!.id, 'case_id': id});
      solvedCases.add(id);
      xp += 10;
      notifyListeners();
      if (Config.live) await _syncProfile();
    } catch (_) {}
  }

  void _clear() {
    name = email = _uid = avatarUrl = null;
    avatarBytes = null;
    grade = 'الثالث الإعدادي';
    phone = '';
    governorate = 'القاهرة';
    address = '';
    isAdmin = false;
    _ready = _viaGoogle = false;
    xp = 0;
    results.clear();
    lessonProgress.clear();
    solvedCases.clear();
  }

  Future<void> signOut() async {
    if (Config.live) {
      try {
        await sb.auth.signOut();
      } catch (_) {}
    }
    _clear();
    notifyListeners();
  }

  // بيرفع صورة الطالب (PNG مربّعة) على مخزن avatars في Supabase. بيرجّع رسالة خطأ أو null لو تمام.
  Future<String?> setAvatarPhoto(Uint8List png) async {
    final prevBytes = avatarBytes;
    avatarBytes = png;
    notifyListeners();
    if (!Config.live || sb.auth.currentUser == null) return null; // وضع تجريبي: الصورة في الذاكرة بس
    try {
      final uid = sb.auth.currentUser!.id;
      final path = '$uid/avatar.png';
      await sb.storage.from('avatars').uploadBinary(path, png, fileOptions: const FileOptions(contentType: 'image/png', upsert: true, cacheControl: '3600'));
      final url = '${sb.storage.from('avatars').getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';
      await sb.auth.updateUser(UserAttributes(data: {'avatar_url': url}));
      avatarUrl = url;
      notifyListeners();
      return null;
    } catch (e) {
      debugPrint('avatar upload failed: $e');
      avatarBytes = prevBytes;
      notifyListeners();
      return 'تعذّر رفع الصورة. جرّب تاني بعد شوية.';
    }
  }

  Future<void> removeAvatarPhoto() async {
    avatarBytes = null;
    avatarUrl = null;
    notifyListeners();
    if (!Config.live || sb.auth.currentUser == null) return;
    try {
      final uid = sb.auth.currentUser!.id;
      await sb.storage.from('avatars').remove(['$uid/avatar.png']);
      await sb.auth.updateUser(UserAttributes(data: {'avatar_url': ''}));
    } catch (_) {}
  }

  void finish(Result r) {
    results.add(r);
    xp += r.score * 10;
    notifyListeners();
    _bg(_syncProfile);
    _bg(() async {
      await sb.from('quiz_results').insert({
        'user_id': sb.auth.currentUser!.id,
        'lesson_id': r.lessonId.isEmpty ? null : r.lessonId,
        'title': r.title,
        'score': r.score,
        'total': r.total,
      });
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  // بتتسجل أول ما الطالب يشغّل الفيديو (من غير ما نحدّث الشاشة عشان الفيديو ما يتأثرش)
  void markWatched(String lessonId) {
    if (!loggedIn || (lessonProgress[lessonId]?.watched ?? false)) return;
    (lessonProgress[lessonId] ??= Progress()).watched = true;
    final now = DateTime.now().toUtc().toIso8601String();
    _bg(() async {
      await sb.from('lesson_progress').upsert(
        {'user_id': sb.auth.currentUser!.id, 'lesson_id': lessonId, 'watched': true, 'watched_at': now},
        onConflict: 'user_id,lesson_id',
      );
    });
  }

  void toggleDone(String lessonId) {
    if (!loggedIn) return;
    final p = lessonProgress[lessonId] ??= Progress();
    p.done = !p.done;
    notifyListeners();
    final now = DateTime.now().toUtc().toIso8601String();
    final done = p.done;
    _bg(() async {
      await sb.from('lesson_progress').upsert(
        {'user_id': sb.auth.currentUser!.id, 'lesson_id': lessonId, 'done': done, 'done_at': done ? now : null},
        onConflict: 'user_id,lesson_id',
      );
    });
  }

  // ───────── للمستر فقط (القاعدة بترفض أي حد غيره) ─────────
  Future<List<Map<String, dynamic>>> _all(String table) async {
    final out = <Map<String, dynamic>>[];
    for (var from = 0;; from += 1000) {
      final r = await sb.from(table).select().order('created_at').range(from, from + 999);
      out.addAll(r);
      if (r.length < 1000) break;
    }
    return out;
  }

  Future<List<Student>> loadStudents() async {
    if (!Config.live) return _demoStudents();
    final ps = await _all('profiles');
    final pr = await _all('lesson_progress');
    final qr = await _all('quiz_results');
    final byP = <String, Map<String, Progress>>{};
    for (final r in pr) {
      (byP['${r['user_id']}'] ??= {})['${r['lesson_id']}'] = Progress(watched: r['watched'] == true, done: r['done'] == true);
    }
    final byQ = <String, List<Result>>{};
    for (final r in qr) {
      (byQ['${r['user_id']}'] ??= []).add(Result('${r['title']}', (r['score'] as num).toInt(), (r['total'] as num).toInt(), '${r['lesson_id'] ?? ''}'));
    }
    return [
      for (final p in ps)
        Student(
          '${p['id']}',
          '${p['name'] ?? ''}'.isEmpty ? 'بدون اسم' : '${p['name']}',
          '${p['grade'] ?? ''}',
          DateTime.tryParse('${p['created_at']}'),
          byP['${p['id']}'] ?? {},
          resultsFrom(p['results']).isNotEmpty ? resultsFrom(p['results']) : (byQ['${p['id']}'] ?? []),
          phone: '${p['phone'] ?? ''}',
          governorate: '${p['governorate'] ?? ''}',
          address: '${p['address'] ?? ''}',
        ),
    ];
  }

  List<Student> _demoStudents() => [
        Student('s1', 'أحمد علي', 'الثالث الإعدادي', null, {'l1': Progress(watched: true, done: true), 'l2': Progress(watched: true)}, [const Result('الفاعل', 4, 5, 'l2')]),
        Student('s2', 'منة الله حسن', 'الثالث الإعدادي', null, {'l1': Progress(watched: true, done: true), 'l2': Progress(watched: true, done: true), 'l3': Progress(watched: true)}, [const Result('الفاعل', 5, 5, 'l2')]),
        Student('s3', 'يوسف محمود', 'الثاني الإعدادي', null, {}, []),
      ];
}

final app = AppState();
