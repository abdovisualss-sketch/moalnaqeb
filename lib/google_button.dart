// شريط «المتابعة بحساب جوجل»: لوجو جوجل الحقيقي + نفس حركة الموقع
// (دخول بالتدريج، رفعة وتوهّج عند المرور، سهم بيتحرك، وشريط بألوان جوجل في الحرف السفلي).
import 'package:flutter/material.dart' hide Text;
import 'core.dart';

const _googleColors = [Color(0xFF4285F4), Color(0xFFEA4335), Color(0xFFFBBC05), Color(0xFF34A853)];

/// الفاصل «أو» + الشريط، بيدخلوا بحركة ناعمة أول ما يظهروا (من غير ما يستنّوا سكرول).
class GoogleSection extends StatelessWidget {
  final VoidCallback onTap;
  final bool loading;
  const GoogleSection({super.key, required this.onTap, this.loading = false});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1000),
        curve: const Interval(.25, 1, curve: Curves.easeOutCubic),
        builder: (_, v, child) => Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: child),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Expanded(child: Divider(color: C.line)),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('أو', style: sans(14, c: C.muted))),
            const Expanded(child: Divider(color: C.line)),
          ]),
          const SizedBox(height: 18),
          GoogleBar(loading: loading, onTap: onTap),
        ]),
      );
}

class GoogleBar extends StatelessWidget {
  final VoidCallback onTap;
  final bool loading;
  const GoogleBar({super.key, required this.onTap, this.loading = false});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Lift(
      dy: -3,
      onTap: loading ? null : onTap,
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        height: 58,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: h ? C.amber : C.line, width: 1.5),
          boxShadow: [
            BoxShadow(color: (h ? C.amber : C.ink).withAlpha(h ? 80 : 16), blurRadius: h ? 24 : 10, offset: Offset(0, h ? 10 : 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16.5),
          child: Stack(children: [
            Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 26,
                  height: 26,
                  child: loading
                      ? const Padding(padding: EdgeInsets.all(3), child: CircularProgressIndicator(strokeWidth: 2.4, color: C.amber))
                      : const GoogleG(size: 26),
                ),
                const SizedBox(width: 12),
                Container(width: 1, height: 24, color: C.line),
                const SizedBox(width: 12),
                Text(loading ? 'جاري فتح جوجل...' : 'المتابعة بحساب جوجل', style: sans(16, w: FontWeight.w800)),
              ]),
            ),
            PositionedDirectional(
              end: 18,
              top: 0,
              bottom: 0,
              child: Center(
                child: AnimatedSlide(
                  offset: Offset((h ? .3 : 0) * (rtl ? -1 : 1), 0),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: h ? 1 : .35,
                    duration: const Duration(milliseconds: 250),
                    child: const Icon(Icons.arrow_forward_rounded, size: 20, color: C.brown), // بتتعكس لوحدها في العربي
                  ),
                ),
              ),
            ),
            // شريط بألوان جوجل في الحرف السفلي
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 3,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final c in _googleColors) Expanded(child: ColoredBox(color: c))]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// لوجو جوجل الرسمي (حرف G بأربع ألوان) مرسوم بالكود، من غير صور ولا مكتبات.
class GoogleG extends StatelessWidget {
  final double size;
  const GoogleG({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _GPainter()));
}

class _GPainter extends CustomPainter {
  static final _parts = <(Color, Path)>[
    (
      Color(0xFFEA4335),
      Path()
        ..moveTo(24, 9.5)
        ..cubicTo(27.54, 9.5, 30.71, 10.72, 33.21, 13.1)
        ..lineTo(40.06, 6.25)
        ..cubicTo(35.9, 2.38, 30.47, 0, 24, 0)
        ..cubicTo(14.62, 0, 6.51, 5.38, 2.56, 13.22)
        ..lineTo(10.54, 19.41)
        ..cubicTo(12.43, 13.72, 17.74, 9.5, 24, 9.5)
        ..close(),
    ),
    (
      Color(0xFF4285F4),
      Path()
        ..moveTo(46.98, 24.55)
        ..cubicTo(46.98, 22.98, 46.83, 21.46, 46.6, 20)
        ..lineTo(24, 20)
        ..lineTo(24, 29.02)
        ..lineTo(36.94, 29.02)
        ..cubicTo(36.36, 31.98, 34.68, 34.5, 32.16, 36.2)
        ..lineTo(39.89, 42.2)
        ..cubicTo(44.4, 38.02, 46.98, 31.84, 46.98, 24.55)
        ..close(),
    ),
    (
      Color(0xFFFBBC05),
      Path()
        ..moveTo(10.53, 28.59)
        ..cubicTo(10.05, 27.14, 9.77, 25.6, 9.77, 24)
        ..cubicTo(9.77, 22.4, 10.04, 20.86, 10.53, 19.41)
        ..lineTo(2.55, 13.22)
        ..cubicTo(0.92, 16.46, 0, 20.12, 0, 24)
        ..cubicTo(0, 27.88, 0.92, 31.54, 2.56, 34.78)
        ..lineTo(10.53, 28.59)
        ..close(),
    ),
    (
      Color(0xFF34A853),
      Path()
        ..moveTo(24, 48)
        ..cubicTo(30.48, 48, 35.93, 45.87, 39.89, 42.19)
        ..lineTo(32.16, 36.19)
        ..cubicTo(30.01, 37.64, 27.24, 38.49, 24, 38.49)
        ..cubicTo(17.74, 38.49, 12.43, 34.27, 10.53, 28.58)
        ..lineTo(2.55, 34.77)
        ..cubicTo(6.51, 42.62, 14.62, 48, 24, 48)
        ..close(),
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    for (final (c, p) in _parts) {
      canvas.drawPath(p, Paint()..color = c..isAntiAlias = true);
    }
  }

  @override
  bool shouldRepaint(_GPainter old) => false;
}
