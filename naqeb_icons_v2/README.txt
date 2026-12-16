فك الضغط في فولدر المشروع الرئيسي (اللي فيه pubspec.yaml) ووافق على الدمج/الاستبدال.

بعد كده ٣ خطوات صغيرة:

١) شاشة البداية في أندرويد ١٢ — افتح الملفين دول:
     android/app/src/main/res/values/styles.xml
     android/app/src/main/res/values-night/styles.xml
   وضيف السطرين دول جوه <style name="LaunchTheme" ...> في الاتنين:

     <item name="android:windowSplashScreenBackground">@color/naqeb_splash_bg</item>
     <item name="android:windowSplashScreenAnimatedIcon">@drawable/naqeb_splash_icon</item>

٢) شاشة البداية الكبيرة جوه التطبيق — في lib/main.dart:
   - ضيف فوق:        import 'boot.dart';
   - وفي أول main() بعد WidgetsFlutterBinding.ensureInitialized(); ضيف:
                      runApp(const BootSplash());

٣) flutter clean  ثم شغّل التطبيق.
   على الموبايل: امسح التطبيق القديم الأول وركّبه تاني، لأن أندرويد بيخزّن الأيقونة وشاشة البداية.
   لو عندك flutter_launcher_icons أو flutter_native_splash في المشروع ماتشغّلهمش، عشان مايكتبوش فوق الملفات دي.

الملفات:
  android/   الأيقونة (عادية + تكيّفية + أحادية لأندرويد ١٣) + شاشة البداية
  windows/   app_icon.ico
  web/       favicon + Icon-192/512 + maskable
  store/     play_store_512.png + naqeb_icon_1024.png
  assets/images/naqeb_mark.png   شعار شاشة البداية الكبيرة
  lib/boot.dart                  شاشة البداية الكبيرة
