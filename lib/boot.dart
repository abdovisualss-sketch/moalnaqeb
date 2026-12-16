// شاشة بداية كبيرة: بتظهر أول ما التطبيق يفتح (قبل تحميل الحساب والدروس).
// بتبدأ بنفس حجم شاشة أندرويد ١٢ وبعدين الشعار يكبّر شوية، فمفيش قفزة.
import 'package:flutter/widgets.dart';

class BootSplash extends StatelessWidget {
  const BootSplash({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: ColoredBox(
          color: const Color(0xFF341706),
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 1, end: 1.5),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, s, child) => Transform.scale(scale: s, child: child),
              child: Image.asset('assets/images/naqeb_mark.png', width: 288, height: 288),
            ),
          ),
        ),
      );
}
