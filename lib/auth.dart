import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'core.dart';
import 'google_io.dart' if (dart.library.js_interop) 'google_web.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool signup = true;
  bool _loading = false;
  bool _obscurePass = true;
  bool _g = false; // استنّى رد جوجل
  String? _errorMsg;
  bool forgot = false, keep = true, _verified = false;
  String? _sentTo; // البريد اللي اتبعتله كود الاستعادة
  String code = '';

  final _k = GlobalKey<FormState>();
  String name = '',
      grade = grades.contains('الثالث الإعدادي') ? 'الثالث الإعدادي' : grades.first,
      phone = '',
      governorate = governorates.contains('القاهرة') ? 'القاهرة' : governorates.first,
      address = '',
      email = '',
      password = '';

  InputDecoration _dec(String l, IconData i, {Widget? suffix}) {
    OutlineInputBorder b(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));
    return InputDecoration(
      labelText: tr(l),
      labelStyle: sans(15, c: C.muted),
      prefixIcon: Icon(i, color: C.brown),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      border: b(C.line),
      enabledBorder: b(C.line),
      focusedBorder: b(C.amber, 2),
    );
  }

  Widget _f(
    String label,
    IconData ic, {
    bool obscure = false,
    bool ltr = false,
    TextInputType? keyboardType,
    bool isPassword = false,
    ValueChanged<String>? on,
    String? Function(String?)? validator,
  }) =>
      TextFormField(
        obscureText: obscure,
        textDirection: ltr ? TextDirection.ltr : null,
        keyboardType: keyboardType,
        onChanged: on,
        validator: validator ?? ((v) => (v == null || v.trim().isEmpty) ? tr('مطلوب') : null),
        style: sans(16, w: FontWeight.w700),
        decoration: _dec(
          label,
          ic,
          suffix: isPassword
              ? IconButton(
                  icon: Icon(_obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: C.muted),
                  onPressed: () => setState(() => _obscurePass = !_obscurePass),
                )
              : null,
        ),
      );

  @override
  void initState() {
    super.initState();
    app.addListener(_onApp);
  }

  // على الموبايل والكمبيوتر الجلسة بتوصل بعد ما المتصفح يرجع، فبنستنى تحميل الحساب ونفتح الصفحة
  void _onApp() {
    if (_g && app.loggedIn && mounted) {
      _g = false;
      context.go(app.isAdmin ? '/admin' : '/profile');
    }
  }

  Future<void> _google() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _errorMsg = null;
      _g = true;
    });
    await app.setKeepLogin(true); // من غيرها init() ممكن يخرّج الطالب أول ما الموقع يرجع من جوجل
    String? error;
    try {
      await startGoogle();
    } catch (_) {
      error = 'ماتمش تسجيل الدخول بجوجل. جرّب تاني.';
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (error != null) {
        _g = false;
        _errorMsg = error;
      }
    });
  }

  void _setForgot(bool v) {
    if (_verified) app.signOut(); // ساب الخطوة في نصها
    setState(() {
      forgot = v;
      signup = false;
      _verified = false;
      _sentTo = null;
      _errorMsg = null;
      code = password = '';
    });
  }

  @override
  void dispose() {
    app.removeListener(_onApp);
    if (_verified) app.signOut();
    super.dispose();
  }

  Widget _link(String t, VoidCallback on) => Lift(dy: -2, onTap: on, builder: (h) => AText(t, sans(14, w: FontWeight.w700, c: h ? C.brown : C.muted)));

  Future<void> _submit() async {
    if (_loading) return;
    _g = false;
    if (!_k.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _errorMsg = null;
    });

    String? error;
    if (!forgot) {
      await app.setKeepLogin(signup || keep);
      final cleanName = name.trim().isNotEmpty ? name.trim() : 'طالبنا';
      error = signup
          ? await app.signUp(cleanName, grade, email, password,
              phone: phone.trim(), governorate: governorate.trim(), address: address.trim())
          : await app.signIn(email, password);
    } else if (_sentTo == null) {
      error = await app.sendResetCode(email);
      if (error == null) _sentTo = email;
    } else {
      if (!_verified) {
        error = await app.verifyResetCode(_sentTo!, code);
        _verified = error == null;
      }
      if (_verified) {
        error = await app.setNewPassword(password);
        if (error == null) await app.setKeepLogin(true);
      }
    }

    if (!mounted) return;
    final done = error == null && (!forgot || _verified);
    if (done) _verified = false;
    setState(() {
      _loading = false;
      _errorMsg = error;
    });
    if (done) context.go(app.isAdmin ? '/admin' : '/profile');
  }

  Widget _form() => Form(
        key: _k,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Reveal(child: Text(forgot ? 'نسيت كلمة السر؟' : (signup ? 'إنشاء حساب جديد' : 'أهلًا بعودتك'), style: disp(36))),
          const SizedBox(height: 8),
          Reveal(
            delay: 80,
            child: Text(
              forgot
                  ? (_sentTo == null ? 'اكتب بريدك وهنبعتلك كود تغيّر بيه كلمة السر.' : 'اكتب الكود اللي وصلك على بريدك وكلمة السر الجديدة.')
                  : (signup ? 'سجّل بياناتك لنحفظ تقدّمك وإنجازاتك.' : 'سجّل دخولك وكمّل من حيث وقفت.'),
              style: sans(17, c: C.muted),
            ),
          ),
          const SizedBox(height: 26),
          if (!forgot) ...[
            _Seg(
              signup,
              (v) => setState(() {
                signup = v;
                _errorMsg = null;
              }),
            ),
            const SizedBox(height: 22),
          ],
          AnimatedSize(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: signup
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _f('الاسم بالكامل', Icons.person_outline, on: (v) => name = v),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: grade,
                      items: [for (final g in grades) DropdownMenuItem(value: g, child: Text(g, style: sans(16, w: FontWeight.w700)))],
                      onChanged: (v) => setState(() => grade = v!),
                      decoration: _dec('الصف الدراسي', Icons.school_outlined),
                    ),
                    const SizedBox(height: 14),
                    _f(
                      'رقم الهاتف',
                      Icons.phone_outlined,
                      ltr: true,
                      keyboardType: TextInputType.phone,
                      on: (v) => phone = v,
                      validator: (v) {
                        final val = (v ?? '').trim();
                        if (val.isEmpty) return tr('مطلوب');
                        if (val.length < 8) return tr('أدخل رقم هاتف صحيح');
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: governorate,
                      items: [
                        for (final gov in governorates)
                          DropdownMenuItem(value: gov, child: Text(gov, style: sans(16, w: FontWeight.w700))),
                      ],
                      onChanged: (v) => setState(() => governorate = v!),
                      decoration: _dec('المحافظة', Icons.location_city_outlined),
                    ),
                    const SizedBox(height: 14),
                    _f('العنوان بالتفصيل', Icons.home_outlined, on: (v) => address = v),
                    const SizedBox(height: 14),
                  ])
                : const SizedBox(width: double.infinity),
          ),
          KeyedSubtree(key: const ValueKey('mail'), child: _f(
            'البريد الإلكتروني (Gmail)',
            Icons.email_outlined,
            ltr: true,
            keyboardType: TextInputType.emailAddress,
            on: (v) => email = v,
            validator: (v) {
              final val = (v ?? '').trim();
              if (val.isEmpty) return tr('مطلوب');
              if (!val.contains('@') || !val.contains('.')) return tr('أدخل بريدًا إلكترونيًا صحيحًا');
              return null;
            },
          )),
          if (forgot && _sentTo != null) ...[
            const SizedBox(height: 14),
            KeyedSubtree(
              key: const ValueKey('code'),
              child: _f('كود التأكيد', Icons.pin_outlined,
                  ltr: true,
                  keyboardType: TextInputType.number,
                  on: (v) => code = v,
                  validator: (v) => (v ?? '').trim().length < 6 ? tr('اكتب الكود كامل') : null),
            ),
          ],
          if (!forgot || _sentTo != null) ...[
          const SizedBox(height: 14),
          KeyedSubtree(key: ValueKey('pass$forgot'), child: _f(
            forgot ? 'كلمة المرور الجديدة' : 'كلمة المرور',
            Icons.lock_outline,
            obscure: _obscurePass,
            isPassword: true,
            on: (v) => password = v,
            validator: (v) {
              if (v == null || v.length < 6) return tr('كلمة المرور ٦ أحرف أو أرقام على الأقل');
              return null;
            },
          )),
          ],
          if (!signup && !forgot) ...[
            const SizedBox(height: 10),
            Row(children: [
              Checkbox(
                value: keep,
                activeColor: C.amber,
                checkColor: C.ink,
                side: const BorderSide(color: C.brown, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                onChanged: (v) => setState(() => keep = v!),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => keep = !keep),
                  child: Text('ابقَني مسجّل الدخول', style: sans(14, w: FontWeight.w700)),
                ),
              ),
              _link('هل نسيت كلمة السر؟', () => _setForgot(true)),
            ]),
          ],
          if (_errorMsg != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: C.red.withAlpha(20),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.red.withAlpha(90)),
              ),
              child: Text(_errorMsg!, style: sans(14, w: FontWeight.w700, c: C.red)),
            ),
          ],
          const SizedBox(height: 26),
          Btn(
            _loading
                ? 'جاري التنفيذ...'
                : forgot
                    ? (_sentTo == null ? 'ابعتلي الكود' : 'غيّر كلمة السر')
                    : (signup ? 'إنشاء الحساب' : 'تسجيل الدخول'),
            _submit,
          ),
          if (!forgot) ...[
            const SizedBox(height: 18),
            Row(children: [
              const Expanded(child: Divider(color: C.line)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('أو', style: sans(14, c: C.muted))),
              const Expanded(child: Divider(color: C.line)),
            ]),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _loading ? null : _google,
              icon: const Icon(Icons.g_mobiledata, size: 32),
              label: Text('المتابعة بحساب جوجل', style: sans(16, w: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: Colors.white,
                foregroundColor: C.ink,
                side: const BorderSide(color: C.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
          if (forgot) ...[
            const SizedBox(height: 18),
            Wrap(alignment: WrapAlignment.spaceBetween, spacing: 16, runSpacing: 10, children: [
              _link('الرجوع لتسجيل الدخول', () => _setForgot(false)),
              if (_sentTo != null && !_verified) _link('إرسال الكود تاني', () => setState(() => _sentTo = null)),
            ]),
          ],
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final n = narrow(context);
    final top = Row(children: [
      Lift(dy: -2, onTap: () => context.go('/'), builder: (_) => Image.asset('assets/images/logo_dark.png', height: 52)),
      const Spacer(),
      Lift(dy: -2, onTap: () => context.go('/'), builder: (h) => AText('الرجوع للرئيسية', sans(15, w: FontWeight.w700, c: h ? C.brown : C.muted))),
    ]);
    final side = SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(n ? 24 : 40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [top, const SizedBox(height: 36), _form()]),
          ),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: C.cream,
      // على الموبايل: نفس التابات السفلية بتاعة باقي الصفحات (حسابي مظلّلة)
      bottomNavigationBar: n ? const BottomTabs(path: '/profile') : null,
      body: n ? side : Row(children: [Expanded(flex: 5, child: side), const Expanded(flex: 4, child: _Brand())]),
    );
  }
}

class _Seg extends StatelessWidget {
  final bool signup;
  final ValueChanged<bool> on;
  const _Seg(this.signup, this.on);
  Widget _t(String l, bool v) => Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => on(v),
          child: SizedBox(height: 46, child: Center(child: AText(l, sans(15, w: FontWeight.w700, c: signup == v ? Colors.white : C.ink)))),
        ),
      );
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(40)),
        child: Stack(children: [
          AnimatedAlign(
            alignment: signup ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            child: FractionallySizedBox(
              widthFactor: .5,
              child: Container(height: 46, decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(40))),
            ),
          ),
          Row(children: [_t('حساب جديد', true), _t('تسجيل الدخول', false)]),
        ]),
      );
}

// حافة موجة للإطار: الجزء اللي فوق الموجة بيبقى برّا الإطار، والباقي جواه بحوافه المدوّرة
class _WaveClip extends CustomClipper<Path> {
  static const amp = 18.0;
  final double top, phase;
  const _WaveClip(this.top, {this.phase = 0});

  @override
  Path getClip(Size s) {
    const r = 36.0, n = 80;
    double y(double x) => top + math.sin(x / s.width * 2 * math.pi * 1.5 + phase) * amp;
    final p = Path()..moveTo(0, y(0));
    for (var i = 1; i <= n; i++) {
      final x = s.width * i / n;
      p.lineTo(x, y(x));
    }
    return p
      ..lineTo(s.width, s.height - r)
      ..arcToPoint(Offset(s.width - r, s.height), radius: const Radius.circular(r))
      ..lineTo(r, s.height)
      ..arcToPoint(Offset(0, s.height - r), radius: const Radius.circular(r))
      ..close();
  }

  @override
  bool shouldReclip(_WaveClip o) => o.top != top || o.phase != phase;
}

// كارت الصورة: إطار بحافة موجة والمستر طالع بدماغه من فوق الإطار.
// محتاج assets/images/teacher_cutout.png (المستر مقصوص من الخلفية، PNG شفاف، متقصوص على حدود جسمه).
// لو الملف مش موجود بيظهر teacher.jpg جوه الإطار بس.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, b) {
            final h = b.maxHeight;
            final frameTop = h * .34; // الموجة عند الجبهة تقريبًا: الشعر برا الإطار والوش جواه
            final personTop = h * .03;
            return Stack(children: [
              // موجة دهبي ورا الإطار
              Positioned.fill(
                child: ClipPath(clipper: _WaveClip(frameTop - 16, phase: .8), child: const ColoredBox(color: C.amber)),
              ),
              Positioned.fill(
                child: ClipPath(
                  clipper: _WaveClip(frameTop),
                  child: Stack(fit: StackFit.expand, children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF3B2714), C.ink]),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(center: const Alignment(0, -.1), radius: .85, colors: [C.amber.withAlpha(80), C.amber.withAlpha(0)]),
                      ),
                    ),
                  ]),
                ),
              ),
              Positioned(
                top: personTop,
                left: 0,
                right: 0,
                bottom: 0,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
                  child: Stack(fit: StackFit.expand, children: [
                    Image.asset(
                      'assets/images/teacher_cutout.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (_, __, ___) => ClipPath(
                        clipper: _WaveClip(frameTop - personTop),
                        child: Image.asset('assets/images/teacher.jpg', fit: BoxFit.cover),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, .58, 1],
                          colors: [C.ink.withAlpha(0), C.ink.withAlpha(0), C.ink.withAlpha(235)],
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
              Positioned(
                left: 44,
                right: 44,
                bottom: 44,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('رحلتك مع العربية تبدأ من هنا', style: disp(36, w: FontWeight.w900, c: Colors.white)),
                  const SizedBox(height: 12),
                  Text('دروس مرتبة، اختبار بعد كل درس، وشارات تحفّزك تكمّل.', style: sans(18, c: Colors.white70, h: 1.8)),
                ]),
              ),
            ]);
          },
        ),
      );
}
