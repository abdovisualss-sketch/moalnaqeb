// إعدادات الربط بـ Supabase.
// سيبهم فاضيين = وضع تجريبي (البيانات في الذاكرة فقط وبتضيع مع إعادة التحميل).
class Config {
  static const supabaseUrl = 'https://ajudzmdlsbomdtjjxzkj.supabase.co';
  static const supabaseAnonKey = 'sb_publishable_xHcEVa_TyG0SbTKY0DoVjQ_7DbSyn_S';

  // للوضع التجريبي فقط: الإيميل اللي بيدخل كمستر.
  // مع Supabase المستر بيتحدد من جدول admins في قاعدة البيانات (شوف supabase/schema.sql).
  static const demoAdminEmail = 'teacher@alnaqeb.online';

  // خلفية الموقع: false = التدرج الهادي | true = لوحة التحقيق (الورق والخيوط)
  static const bool classicBoard = false;

  // دومين الموقع (من غير / في الآخر). تطبيق الأندرويد والكمبيوتر بيفتحوا الموقع ويحمّلوا منه.
  static const webUrl = 'https://alnaqeb.online';

  // ملفات التنزيل: حطها في فولدر web/downloads/ جوه المشروع، وتتنسخ مع build الموقع.
  // سيب الاسم فاضي ('') لو الملف لسه مش جاهز، وهيظهر "قريبًا".
  static const androidFile = 'downloads/alnaqeb.apk';
  static const desktopFile = 'downloads/alnaqeb-setup.exe';

  static bool get live => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
