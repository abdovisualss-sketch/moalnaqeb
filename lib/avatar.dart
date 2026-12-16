// الصورة الشخصية: الطالب يرفع صورته من جهازه (بتتخزّن في Supabase Storage)
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:image_picker/image_picker.dart';
import 'core.dart';
import 'scene.dart';

// أرقام عربية (٠١٢٣…) عشان الأرقام تبقى موحّدة في كل الصفحات
String arNum(Object n) {
  if (prefs.isEn) return '$n';
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return '$n'.split('').map((ch) {
    final i = int.tryParse(ch);
    return i == null ? ch : d[i];
  }).join();
}

// بيقصّ الصورة مربّعة من النص ويصغّرها (٤٨٠×٤٨٠) ويحوّلها PNG: نفس الشكل على كل المنصات وحجم صغير
Future<Uint8List> squarePng(Uint8List bytes, {int side = 480}) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final img = (await codec.getNextFrame()).image;
  final s = math.min(img.width, img.height).toDouble();
  final src = Rect.fromLTWH((img.width - s) / 2, (img.height - s) / 2, s, s);
  final rec = ui.PictureRecorder();
  Canvas(rec).drawImageRect(img, src, Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()), Paint()..filterQuality = FilterQuality.high);
  final out = await rec.endRecording().toImage(side, side);
  final data = await out.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  out.dispose();
  return data!.buffer.asUint8List();
}

// صورة الطالب لو رفع واحدة، وغير كده أول حرف من اسمه
class UserAvatar extends StatelessWidget {
  final double size;
  const UserAvatar({super.key, this.size = 104});

  @override
  Widget build(BuildContext context) {
    final name = (app.name ?? '').trim();
    final letter = Container(
      color: C.amber,
      alignment: Alignment.center,
      child: Text(name.isEmpty ? '؟' : name.substring(0, 1), style: disp(size * .45, w: FontWeight.w900)),
    );
    final bytes = app.avatarBytes, url = app.avatarUrl;
    final Widget photo = bytes != null
        ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
        : url != null
            ? Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => letter, loadingBuilder: (_, child, p) => p == null ? child : letter)
            : letter;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: C.amber,
        shape: BoxShape.circle,
        border: Border.all(color: C.amber, width: 3),
        boxShadow: [BoxShadow(color: C.amber.withAlpha(70), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: ClipOval(child: SizedBox.expand(child: photo)),
    );
  }
}

// ───────── تغيير الصورة ─────────
Future<void> showAvatarDialog(BuildContext context) => showDialog<void>(context: context, builder: (_) => const _AvatarDialog());

class _AvatarDialog extends StatefulWidget {
  const _AvatarDialog();
  @override
  State<_AvatarDialog> createState() => _AvatarDialogState();
}

class _AvatarDialogState extends State<_AvatarDialog> {
  bool busy = false;
  String? err;

  bool get _canCamera => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _pick(ImageSource src) async {
    setState(() {
      busy = true;
      err = null;
    });
    String? e;
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1200, maxHeight: 1200, imageQuality: 90);
      if (x == null) {
        if (mounted) setState(() => busy = false);
        return;
      }
      final raw = await x.readAsBytes();
      if (raw.length > 15 * 1024 * 1024) {
        e = 'الصورة كبيرة قوي. اختار صورة أصغر.';
      } else {
        Uint8List png;
        try {
          png = await squarePng(raw);
        } catch (_) {
          png = Uint8List(0);
        }
        e = png.isEmpty ? 'الصورة دي مش مدعومة. اختار صورة JPG أو PNG.' : await app.setAvatarPhoto(png);
      }
    } catch (_) {
      e = 'تعذّر اختيار الصورة. جرّب تاني.';
    }
    if (!mounted) return;
    if (e == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        busy = false;
        err = e;
      });
    }
  }

  Future<void> _remove() async {
    setState(() => busy = true);
    await app.removeAvatarPhoto();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final n = narrow(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final has = app.avatarBytes != null || app.avatarUrl != null;
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Paper(
                  pad: n ? 22 : 32,
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('صورتك الشخصية', style: disp(28)),
                    const SizedBox(height: 6),
                    Text('اختار صورة من جهازك، وهتتقصّ مربّعة تلقائيًا.', style: sans(16, c: C.muted)),
                    const SizedBox(height: 22),
                    Center(child: UserAvatar(size: 120)),
                    const SizedBox(height: 24),
                    Btn(busy ? 'جاري الرفع...' : (has ? 'غيّر الصورة' : 'اختر صورة من جهازك'), busy ? () {} : () => _pick(ImageSource.gallery)),
                    if (_canCamera) ...[
                      const SizedBox(height: 10),
                      Btn('التقط صورة بالكاميرا', busy ? () {} : () => _pick(ImageSource.camera), outline: true),
                    ],
                    if (has) ...[
                      const SizedBox(height: 10),
                      Btn('احذف الصورة', busy ? () {} : _remove, outline: true),
                    ],
                    if (err != null) ...[
                      const SizedBox(height: 14),
                      Text(err!, textAlign: TextAlign.center, style: sans(14, w: FontWeight.w700, c: C.red, h: 1.6)),
                    ],
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.center,
                      child: TextButton(onPressed: busy ? null : () => Navigator.of(context).pop(), child: Text('إغلاق', style: sans(15, w: FontWeight.w700, c: C.muted))),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ───────── شريط التقدّم: صورة الطالب بتمشي عليه لحد المستوى الجاي ─────────
class LevelProgress extends StatelessWidget {
  final double value;
  final int level;
  final bool onDark;
  const LevelProgress({super.key, required this.value, required this.level, this.onDark = true});

  static const _trackH = 16.0, _flag = 30.0, _mark = 40.0, _height = 52.0;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0).toDouble();
    return LayoutBuilder(builder: (context, bc) {
      final w = bc.maxWidth.isFinite ? bc.maxWidth : 320.0;
      final trackW = w - _flag / 2;
      return TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: v),
        duration: const Duration(milliseconds: 1500),
        curve: Curves.easeOutCubic,
        builder: (_, t, __) {
          final fillW = trackW * t;
          final mx = (fillW - _mark / 2).clamp(0.0, math.max(0.0, w - _mark)).toDouble();
          return SizedBox(
            width: double.infinity,
            height: _height,
            child: Stack(clipBehavior: Clip.none, children: [
              PositionedDirectional(
                start: 0,
                end: _flag / 2,
                bottom: (_height - _trackH) / 2,
                height: _trackH,
                child: Container(
                  decoration: BoxDecoration(
                    color: onDark ? Colors.white.withAlpha(28) : C.line,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: onDark ? Colors.white24 : Colors.black12),
                  ),
                ),
              ),
              if (fillW > 2)
                PositionedDirectional(
                  start: 0,
                  bottom: (_height - _trackH) / 2,
                  height: _trackH,
                  width: fillW,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(begin: AlignmentDirectional.centerStart, end: AlignmentDirectional.centerEnd, colors: [Color(0xFFF7C566), C.amber]),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: C.amber.withAlpha(110), blurRadius: 14)],
                    ),
                  ),
                ),
              // علم المستوى الجاي
              PositionedDirectional(
                end: 0,
                bottom: (_height - _flag) / 2,
                child: Tooltip(
                  message: tr('المستوى ${arNum(level + 1)}'),
                  child: Container(
                    width: _flag,
                    height: _flag,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: C.ink, shape: BoxShape.circle, border: Border.all(color: C.amber, width: 2.5)),
                    child: Text(arNum(level + 1), style: sans(13, w: FontWeight.w900, c: C.amber, h: 1)),
                  ),
                ),
              ),
              // صورة الطالب على طرف الجزء المقطوع
              PositionedDirectional(
                start: mx,
                bottom: (_height - _mark) / 2,
                child: Container(
                  width: _mark,
                  height: _mark,
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5), boxShadow: [BoxShadow(color: Colors.black.withAlpha(90), blurRadius: 10, offset: const Offset(0, 3))]),
                  child: ClipOval(child: UserAvatar(size: _mark - 5)),
                ),
              ),
            ]),
          );
        },
      );
    });
  }
}
