// شاشة «كمّل بياناتك»: بتظهر لأي طالب دخل بجوجل لأول مرة، والراوتر (main.dart) بيوديه لها لحد ما يكمّل.
import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'core.dart';

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({super.key});
  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final _k = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  late String name = (app.name ?? '').trim();
  late String grade = grades.contains(app.grade) ? app.grade : grades.first;
  late String governorate = governorates.contains(app.governorate) ? app.governorate : governorates.first;
  String phone = '', address = '';

  InputDecoration _dec(String l, IconData i) {
    OutlineInputBorder b(Color c, [double w = 1]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));
    return InputDecoration(
      labelText: tr(l),
      labelStyle: sans(15, c: C.muted),
      prefixIcon: Icon(i, color: C.brown),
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
    String? initial,
    bool ltr = false,
    TextInputType? keyboardType,
    required ValueChanged<String> on,
    String? Function(String?)? validator,
  }) =>
      TextFormField(
        initialValue: initial,
        textDirection: ltr ? TextDirection.ltr : null,
        keyboardType: keyboardType,
        onChanged: on,
        validator: validator ?? ((v) => (v == null || v.trim().isEmpty) ? tr('مطلوب') : null),
        style: sans(16, w: FontWeight.w700),
        decoration: _dec(label, ic),
      );

  Future<void> _save() async {
    if (_saving || !_k.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await app.completeProfile(
      name: name,
      grade: grade,
      phone: phone,
      governorate: governorate,
      address: address,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = err;
    });
    if (err == null) context.go('/profile');
  }

  @override
  Widget build(BuildContext context) {
    final n = narrow(context);
    return Scaffold(
      backgroundColor: C.cream,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(n ? 24 : 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _k,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(child: Image.asset('assets/images/logo_dark.png', height: 52)),
                  const SizedBox(height: 32),
                  Reveal(child: Text('أهلًا بيك في منصة النقيب', style: disp(32))),
                  const SizedBox(height: 8),
                  Reveal(
                    delay: 80,
                    child: Text('كمّل بياناتك مرة واحدة بس عشان نحفظ تقدّمك وإنجازاتك.', style: sans(17, c: C.muted)),
                  ),
                  const SizedBox(height: 26),
                  _f('الاسم بالكامل', Icons.person_outline, initial: name, on: (v) => name = v),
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
                      for (final gov in governorates) DropdownMenuItem(value: gov, child: Text(gov, style: sans(16, w: FontWeight.w700))),
                    ],
                    onChanged: (v) => setState(() => governorate = v!),
                    decoration: _dec('المحافظة', Icons.location_city_outlined),
                  ),
                  const SizedBox(height: 14),
                  _f('العنوان بالتفصيل', Icons.home_outlined, on: (v) => address = v),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: C.red.withAlpha(20),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: C.red.withAlpha(90)),
                      ),
                      child: Text(_error!, style: sans(14, w: FontWeight.w700, c: C.red)),
                    ),
                  ],
                  const SizedBox(height: 26),
                  Btn(_saving ? 'جاري الحفظ...' : 'حفظ ومتابعة', _save),
                  const SizedBox(height: 18),
                  Center(
                    child: Lift(
                      dy: -2,
                      onTap: () async {
                        await app.signOut();
                        if (context.mounted) context.go('/auth');
                      },
                      builder: (h) => AText('مش حسابك؟ تسجيل الخروج', sans(14, w: FontWeight.w700, c: h ? C.brown : C.muted)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
