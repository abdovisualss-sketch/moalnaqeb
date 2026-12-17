// تسجيل جوجل على الموقع: الصفحة بتروح لجوجل وترجع
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> startGoogle() => Supabase.instance.client.auth.signInWithOAuth(OAuthProvider.google, redirectTo: Uri.base.origin);
