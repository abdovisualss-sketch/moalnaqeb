// تسجيل جوجل على الأندرويد والكمبيوتر
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

HttpServer? _server;

Future<void> startGoogle() async {
  final auth = Supabase.instance.client.auth;
  if (Platform.isAndroid || Platform.isIOS) {
    await auth.signInWithOAuth(OAuthProvider.google, redirectTo: 'online.alnaqeb.app://login-callback', authScreenLaunchMode: LaunchMode.externalApplication);
    return;
  }
  // الكمبيوتر: بنستقبل رد جوجل على سيرفر محلي صغير
  await _server?.close(force: true);
  final server = _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 54321);
  try {
    final res = await auth.getOAuthSignInUrl(provider: OAuthProvider.google, redirectTo: 'http://localhost:54321/auth');
    await launchUrl(Uri.parse('${res.url}'), mode: LaunchMode.externalApplication);
    await for (final req in server.timeout(const Duration(minutes: 3))) {
      final code = req.uri.queryParameters['code'];
      final failed = req.uri.queryParameters['error'] != null;
      req.response
        ..headers.contentType = ContentType.html
        ..write('<meta charset="utf-8"><h2 dir="rtl" style="text-align:center">${code != null ? 'تمام، ارجع للتطبيق.' : 'ماتمش تسجيل الدخول.'}</h2>');
      await req.response.close();
      if (code != null) await auth.exchangeCodeForSession(code);
      if (code != null || failed) break;
    }
  } finally {
    await server.close(force: true);
  }
}
