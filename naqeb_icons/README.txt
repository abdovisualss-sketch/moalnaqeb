فك الضغط في فولدر المشروع الرئيسي (اللي فيه pubspec.yaml) ووافق على الدمج/الاستبدال.

android/  ← أيقونة الأندرويد: عادية + تكيّفية (دايرة/مربع) + أحادية اللون لأندرويد ١٣
windows/  ← windows/runner/resources/app_icon.ico (كل المقاسات)
web/      ← favicon + Icon-192/512 + Icon-maskable-192/512
store/    ← play_store_512.png (جوجل بلاي) + naqeb_icon_1024.png (نسخة أصلية)

بعد الاستبدال:  flutter clean   ثم شغّل التطبيق تاني.
لو عندك flutter_launcher_icons في المشروع، ماتشغّلوش، عشان مايكتبش فوق دول.
