import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin.dart';
import 'auth.dart';
import 'complete.dart';
import 'config.dart';
import 'core.dart';
import 'home.dart';
import 'lesson.dart';
import 'profile.dart';
import 'settings.dart';
import 'tasks.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Config.live) {
    await Supabase.initialize(url: Config.supabaseUrl, anonKey: Config.supabaseAnonKey);
  }
  await app.init();
  await content.load();
  await prefs.load();
  runApp(const NaqebApp());
}

final supabase = Supabase.instance.client;

final _router = GoRouter(
  refreshListenable: app,
  redirect: (context, state) {
    final p = state.matchedLocation;
    // طالب دخل بجوجل لأول مرة: مايخرجش من شاشة «كمّل بياناتك» لحد ما يكمّلها
    if (app.loggedIn && app.needsProfile && p != '/complete') return '/complete';
    if (p == '/complete' && !(app.loggedIn && app.needsProfile)) return app.loggedIn ? '/profile' : '/auth';
    if (!app.loggedIn && (p == '/profile' || p == '/achievements' || p == '/tasks')) return '/auth';
    if (p == '/admin' && !app.isAdmin) return app.loggedIn ? '/' : '/auth';
    return null;
  },
  routes: [
    _page('/', (s) => const HomePage()),
    _page('/auth', (s) => const AuthPage()),
    _page('/complete', (s) => const CompleteProfilePage()),
    _page('/lesson', (s) => LessonPage(grade: int.tryParse(s.uri.queryParameters['g'] ?? ''), lessonId: s.uri.queryParameters['l'])),
    _page('/profile', (s) => const ProfilePage()),
    _page('/achievements', (s) => const AchievementsPage()),
    _page('/tasks', (s) => const TasksPage()),
    _page('/settings', (s) => const SettingsPage()),
    _page('/admin', (s) => const AdminPage()),
  ],
);

GoRoute _page(String path, Widget Function(GoRouterState s) build) => GoRoute(
      path: path,
      pageBuilder: (c, s) => CustomTransitionPage<void>(
        key: s.pageKey,
        child: build(s),
        transitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: (c, a, sa, child) {
          final t = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: t,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, .02), end: Offset.zero).animate(t),
              child: child,
            ),
          );
        },
      ),
    );

class NaqebApp extends StatelessWidget {
  const NaqebApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: prefs, // الوضع وحجم الخط واللغة من صفحة الإعدادات
        builder: (context, _) => MaterialApp.router(
          title: 'منصة النقيب',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'ThmanyahSans',
            colorScheme: ColorScheme.fromSeed(seedColor: C.amber),
            scaffoldBackgroundColor: C.cream,
          ),
          routerConfig: _router,
          builder: (c, child) {
            final mq = MediaQuery.of(c);
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(1) * prefs.fontScale)),
              child: Directionality(textDirection: prefs.isEn ? TextDirection.ltr : TextDirection.rtl, child: child!),
            );
          },
        ),
      );
}
