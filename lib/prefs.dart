// إعدادات المستخدم: الوضع (داكن/فاتح) + حجم الخط + اللغة.
// بتتحفظ على الجهاز وبترجع زي ما هي بعد قفل التطبيق.
// محتاجة حزمة shared_preferences في pubspec.yaml (flutter pub add shared_preferences).
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

// درجات حجم الخط (١٠٠٪ = الحجم العادي)
const fontSteps = <double>[0.85, 1.0, 1.15, 1.3, 1.5];

class UiPrefs extends ChangeNotifier {
  bool dark = true; // الوضع الداكن هو الشكل الأصلي للمنصة
  int fontStep = 1; // رقم الدرجة في fontSteps
  String lang = 'ar'; // 'ar' أو 'en'

  bool get isEn => lang == 'en';
  double get fontScale => fontSteps[fontStep];
  bool get isDefault => dark && fontStep == 1 && lang == 'ar';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      dark = p.getBool('ui_dark') ?? true;
      final f = p.getInt('ui_font') ?? 1;
      fontStep = f < 0 ? 0 : (f >= fontSteps.length ? fontSteps.length - 1 : f);
      lang = p.getString('ui_lang') == 'en' ? 'en' : 'ar';
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('ui_dark', dark);
      await p.setInt('ui_font', fontStep);
      await p.setString('ui_lang', lang);
    } catch (_) {}
  }

  void setDark(bool v) {
    if (dark == v) return;
    dark = v;
    _apply(true);
  }

  void setFont(int i) {
    final s = i < 0 ? 0 : (i >= fontSteps.length ? fontSteps.length - 1 : i);
    if (fontStep == s) return;
    fontStep = s;
    _apply(false);
  }

  void setLang(String l) {
    final v = l == 'en' ? 'en' : 'ar';
    if (lang == v) return;
    lang = v;
    _apply(true);
  }

  void reset() {
    if (isDefault) return;
    dark = true;
    fontStep = 1;
    lang = 'ar';
    _apply(true);
  }

  // all = true: الألوان واللغة بتتقرا في build كذا ودجت (وبعضها const)، فبنجبر الشجرة كلها تبني نفسها من جديد
  void _apply(bool all) {
    notifyListeners();
    if (all) _rebuildAll();
    _save();
  }
}

void _rebuildAll() {
  void visit(Element e) {
    e.markNeedsBuild();
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
}

final prefs = UiPrefs();
