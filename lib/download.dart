// قسم "حمّل المنصة": بيغيّر الكلام وترتيب الكروت حسب المنصة اللي الطالب فاتح منها.
//   موقع        ← تطبيق الكمبيوتر + تطبيق الأندرويد
//   أندرويد     ← الموقع + تطبيق الكمبيوتر
//   كمبيوتر     ← تطبيق الأندرويد + الموقع
// الروابط من lib/config.dart. أي رابط فاضي بيظهر معاه "قريبًا" بدل الزرار.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';
import 'core.dart';
import 'scene.dart';

enum AppPlatform { web, android, desktop, other }

AppPlatform get currentPlatform {
  if (kIsWeb) return AppPlatform.web;
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return AppPlatform.android;
    case TargetPlatform.windows:
    case TargetPlatform.macOS:
    case TargetPlatform.linux:
      return AppPlatform.desktop;
    default:
      return AppPlatform.other;
  }
}

enum _Target { site, android, desktop }

class _Dl {
  final IconData icon;
  final String title, desc, button, url;
  const _Dl(this.icon, this.title, this.desc, this.button, this.url);
}

// على الموقع الرابط بيبقى من نفس الدومين اللي الطالب فاتحه، وعلى التطبيقات من Config.webUrl
String _abs(String path) => path.isEmpty ? '' : '${kIsWeb ? Uri.base.origin : Config.webUrl}/$path';

final _info = {
  _Target.site: _Dl(Icons.language_rounded, 'افتح الموقع', 'ادخل المنصة من أي متصفح من غير تثبيت، وحسابك وتقدّمك زي ما هما.', 'افتح الموقع', Config.webUrl),
  _Target.android: _Dl(Icons.android_rounded, 'تطبيق الأندرويد', 'ذاكر من موبايلك في أي وقت، وكمّل من حيث وقفت.', 'نزّل تطبيق الأندرويد', _abs(Config.androidFile)),
  _Target.desktop: _Dl(Icons.desktop_windows_rounded, 'تطبيق الكمبيوتر', 'شاشة أكبر وتركيز أكتر وإنت بتذاكر.', 'نزّل تطبيق الكمبيوتر', _abs(Config.desktopFile)),
};

Future<void> _open(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank');
  } catch (_) {}
}

class DownloadSection extends StatelessWidget {
  const DownloadSection({super.key});

  @override
  Widget build(BuildContext context) {
    final p = currentPlatform;
    // على الموقع: لو المتصفح على أندرويد أو ويندوز بنقدّم التطبيق المناسب له الأول
    final os = kIsWeb ? defaultTargetPlatform : null;
    final webOnPhone = os == TargetPlatform.android;
    final String title, sub;
    final List<_Target> targets;
    switch (p) {
      case AppPlatform.web:
        title = 'حمّل المنصة على جهازك';
        sub = 'تطبيق للكمبيوتر وتطبيق للأندرويد، بنفس الدروس والاختبارات وتقدّمك محفوظ على حسابك.';
        targets = webOnPhone ? [_Target.android, _Target.desktop] : [_Target.desktop, _Target.android];
        break;
      case AppPlatform.android:
        title = 'ذاكر من الكمبيوتر كمان';
        sub = 'حسابك واحد على كل أجهزتك. افتح الموقع من أي متصفح، أو نزّل تطبيق الكمبيوتر.';
        targets = [_Target.site, _Target.desktop];
        break;
      case AppPlatform.desktop:
        title = 'خد المنصة معاك في موبايلك';
        sub = 'نزّل تطبيق الأندرويد، أو افتح الموقع من أي متصفح.';
        targets = [_Target.android, _Target.site];
        break;
      case AppPlatform.other:
        title = 'ذاكر من أي جهاز';
        sub = 'افتح الموقع من أي متصفح، أو نزّل تطبيق الكمبيوتر.';
        targets = [_Target.site, _Target.desktop];
        break;
    }
    final suggested = kIsWeb && (os == TargetPlatform.android || os == TargetPlatform.windows) ? targets.first : null;
    return Wide(
      pad: 80,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Reveal(child: Text(title, style: disp(38, c: Th.head))),
        const SizedBox(height: 8),
        Reveal(delay: 80, child: Text(sub, style: sans(18, c: Th.fg2, h: 1.7))),
        const SizedBox(height: 36),
        Grid(cols: targets.length, [
          for (var i = 0; i < targets.length; i++) Reveal(delay: i * 110, child: _DlCard(_info[targets[i]]!, suggested == targets[i])),
        ]),
      ]),
    );
  }
}

class _DlCard extends StatelessWidget {
  final _Dl d;
  final bool suggested;
  const _DlCard(this.d, this.suggested);

  @override
  Widget build(BuildContext context) => Tilt(
        max: .2,
        child: Paper(
          child: LayoutBuilder(builder: (context, bc) {
            final wide = bc.maxWidth > 420;
            final icon = Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: C.ink, shape: BoxShape.circle),
              child: Icon(d.icon, color: C.amber, size: 32),
            );
            final text = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(d.title, style: disp(22)),
                if (suggested)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: C.amber, borderRadius: BorderRadius.circular(20)),
                    child: Text('الأنسب لجهازك', style: sans(12, w: FontWeight.w700)),
                  ),
              ]),
              const SizedBox(height: 8),
              Text(d.desc, style: sans(16, c: C.muted, h: 1.7)),
              const SizedBox(height: 20),
              if (d.url.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(border: Border.all(color: C.muted), borderRadius: BorderRadius.circular(30)),
                  child: Text('قريبًا', style: sans(15, w: FontWeight.w700, c: C.muted)),
                )
              else
                Btn(d.button, () => _open(d.url), ink: true),
            ]);
            return wide
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [icon, const SizedBox(width: 20), Expanded(child: text)])
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [icon, const SizedBox(height: 18), text]);
          }),
        ),
      );
}
